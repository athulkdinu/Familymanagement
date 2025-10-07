import 'dart:async';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'dart:developer' as developer;
import '../models/models.dart';
import 'database_helper.dart';
import 'package:sqflite/sqflite.dart';
import 'log_service.dart';
import 'package:flutter/foundation.dart';

// Add a DatabaseChangeNotifier class to handle notifications
class DatabaseChangeNotifier {
  static final DatabaseChangeNotifier _instance =
      DatabaseChangeNotifier._internal();

  factory DatabaseChangeNotifier() {
    return _instance;
  }

  DatabaseChangeNotifier._internal();

  final _dashboardUpdateController = StreamController<void>.broadcast();
  Stream<void> get dashboardUpdates => _dashboardUpdateController.stream;

  void notifyDashboardUpdate() {
    _dashboardUpdateController.add(null);
  }

  void dispose() {
    _dashboardUpdateController.close();
  }
}

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  late final DatabaseHelper _dbHelper;
  late Future<Database> _db;
  String? _dbPath;
  final LogService _logService = LogService();

  // Add notifier instance
  final DatabaseChangeNotifier _notifier = DatabaseChangeNotifier();

  // Add convenience getter for the notifier
  DatabaseChangeNotifier get notifier => _notifier;

  // Add a queue system for database transactions
  final _dbOperationQueue = <Future>[];
  Completer<void> _dbOperationLock = Completer<void>()..complete();

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal() {
    _dbHelper = DatabaseHelper();
    _db = _initDb();
  }

  Future<Database> get database => _db;

  Future<String?> get databasePath => _db.then((_) => _dbPath);

  // Add a synchronized method to run database transactions safely
  Future<T> _synchronized<T>(Future<T> Function() operation) async {
    final lock = _dbOperationLock.future;
    final completer = Completer<void>();
    final operationId = DateTime.now().millisecondsSinceEpoch;
    _dbOperationQueue.add(completer.future);

    developer.log(
        'Operation #$operationId entering queue. Queue length: ${_dbOperationQueue.length}',
        name: 'DatabaseSync');

    try {
      // Wait for previous operations to complete
      if (_dbOperationQueue.length > 1) {
        developer.log('Operation #$operationId waiting for lock...',
            name: 'DatabaseSync');
        await lock;
        developer.log('Operation #$operationId acquired lock',
            name: 'DatabaseSync');
      }

      // Add a small delay to ensure transaction isolation
      if (_dbOperationQueue.length > 1) {
        await Future.delayed(const Duration(milliseconds: 100));
      }

      // Run the operation with retry logic for database locks
      T result;
      int retryCount = 0;
      const maxRetries = 3;

      while (true) {
        try {
          developer.log(
              'Operation #$operationId executing${retryCount > 0 ? " (retry $retryCount)" : ""}',
              name: 'DatabaseSync');
          result = await operation();
          break; // Success, exit loop
        } catch (e) {
          if (e.toString().contains('database is locked') &&
              retryCount < maxRetries) {
            // Database lock error - retry after a delay
            retryCount++;
            developer.log(
                'Operation #$operationId encountered database lock, retrying ($retryCount/$maxRetries)...',
                name: 'DatabaseSync',
                error: e);
            await Future.delayed(Duration(milliseconds: 500 * retryCount));
          } else {
            // Other error or max retries reached - rethrow
            rethrow;
          }
        }
      }

      developer.log('Operation #$operationId completed successfully',
          name: 'DatabaseSync');
      return result;
    } finally {
      // Allow next operation to run
      _dbOperationLock = completer;
      _dbOperationQueue.removeAt(0);
      completer.complete();
      developer.log(
          'Operation #$operationId released lock. Queue length: ${_dbOperationQueue.length}',
          name: 'DatabaseSync');
    }
  }

  // Add transaction method that uses synchronization
  Future<T> runInTransaction<T>(
      Future<T> Function(Transaction txn) action) async {
    return _synchronized(() async {
      final db = await _db;

      // Use a retry approach for transactions
      int retryCount = 0;
      const maxRetries = 3;

      while (true) {
        try {
          return await db.transaction(action);
        } catch (e) {
          if (e.toString().contains('database is locked') &&
              retryCount < maxRetries) {
            // Database lock error - retry after a delay
            retryCount++;
            developer.log(
                'Transaction encountered database lock, retrying ($retryCount/$maxRetries)...',
                name: 'DatabaseSync',
                error: e);
            await Future.delayed(Duration(milliseconds: 500 * retryCount));
          } else {
            // Other error or max retries reached - rethrow
            rethrow;
          }
        }
      }
    });
  }

  Future<Database> _initDb() async {
    try {
      // Initialize FFI for Windows
      sqfliteFfiInit();

      final db = await _dbHelper.database;
      _dbPath = join(
          await databaseFactoryFfi.getDatabasesPath(), 'family_manager.db');
      if (kDebugMode) {
        developer.log('Database initialized at: $_dbPath',
            name: 'DatabaseService');
      }
      developer.log('Database initialized successfully',
          name: 'DatabaseService');
      return db;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        developer.log('ERROR: Failed to initialize database: $e',
            name: 'DatabaseService');
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      }
      developer.log('Database initialization failed',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Family methods
  Future<int> insertFamily(Family family) async {
    try {
      final db = await _db;
      developer.log('Inserting family: ${family.familyId}',
          name: 'DatabaseService');
      final result = await db.insert('family', family.toMap());
      developer.log('Family inserted successfully with result: $result',
          name: 'DatabaseService');
      // Insert event_assignment for Previous Debt (event_id=0)
      await db.insert('event_assignment', {
        'family_id': family.familyId,
        'event_id': 0,
        'event_name': 'Previous Debt',
        'is_paid': family.debt == 0 ? 1 : 0,
        'remaining': family.debt,
      });
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to insert family: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to insert family',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<List<Family>> getAllFamilies() async {
    try {
      final db = await _db;
      developer.log('Fetching all families', name: 'DatabaseService');
      final List<Map<String, dynamic>> maps = await db.query('family');
      developer.log('Retrieved ${maps.length} families',
          name: 'DatabaseService');
      return List.generate(maps.length, (i) {
        return Family.fromMap(maps[i]);
      });
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get all families: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get all families',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<Family?> getFamily(String familyId) async {
    try {
      final db = await _db;
      developer.log('Fetching family with ID: $familyId',
          name: 'DatabaseService');
      final List<Map<String, dynamic>> maps = await db.query(
        'family',
        where: 'family_id = ?',
        whereArgs: [familyId],
      );

      if (maps.isEmpty) {
        developer.log('No family found with ID: $familyId',
            name: 'DatabaseService');
        return null;
      }
      developer.log('Family found: ${maps.first}', name: 'DatabaseService');
      return Family.fromMap(maps.first);
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get family: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get family with ID: $familyId',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> updateFamily(Family family) async {
    try {
      final db = await _db;
      developer.log('Updating family: ${family.familyId}',
          name: 'DatabaseService');

      // Log the values being updated
      developer.log('Updating family with values: ${family.toMap()}',
          name: 'DatabaseService');

      final result = await db.update(
        'family',
        family.toMap(),
        where: 'family_id = ?',
        whereArgs: [family.familyId],
      );

      // Verify the update by reading back the family
      final List<Map<String, dynamic>> updatedFamily = await db.query(
        'family',
        where: 'family_id = ?',
        whereArgs: [family.familyId],
      );

      if (updatedFamily.isNotEmpty) {
        developer.log('Family after update: ${updatedFamily.first}',
            name: 'DatabaseService');
      }

      developer.log('Family updated with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to update family: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to update family',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> deleteFamily(String familyId) async {
    try {
      final db = await _db;
      developer.log('Deleting family: $familyId', name: 'DatabaseService');
      final result = await db.delete(
        'family',
        where: 'family_id = ?',
        whereArgs: [familyId],
      );
      developer.log('Family deleted with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to delete family: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to delete family',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Member methods
  Future<int> insertMember(Member member) async {
    try {
      final db = await _db;
      developer.log(
          'Inserting member: ${member.memberName} for family: ${member.familyId}',
          name: 'DatabaseService');
      final result = await db.insert('member', member.toMap());
      developer.log('Member inserted successfully with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to insert member: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to insert member',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> updateMember(Member member) async {
    try {
      final db = await _db;
      developer.log('Updating member: ${member.memberId}',
          name: 'DatabaseService');
      final result = await db.update(
        'member',
        member.toMap(),
        where: 'member_id = ?',
        whereArgs: [member.memberId],
      );
      developer.log('Member updated with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to update member: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to update member',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<List<Member>> getMembersByFamily(String familyId) async {
    try {
      final db = await _db;
      developer.log('Fetching members for family: $familyId',
          name: 'DatabaseService');
      final List<Map<String, dynamic>> maps = await db.query(
        'member',
        where: 'family_id = ?',
        whereArgs: [familyId],
      );
      developer.log('Retrieved ${maps.length} members for family: $familyId',
          name: 'DatabaseService');
      return List.generate(maps.length, (i) {
        return Member.fromMap(maps[i]);
      });
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get members for family: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get members for family: $familyId',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Event methods
  Future<int> insertEvent(Event event) async {
    try {
      final db = await _db;
      developer.log('Inserting event: ${event.eventName}',
          name: 'DatabaseService');
      final result = await db.insert('events', event.toMap());
      developer.log('Event inserted successfully with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to insert event: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to insert event',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> updateEvent(Event event) async {
    try {
      final db = await _db;
      developer.log('Updating event: ${event.eventId}',
          name: 'DatabaseService');
      _logService.log('Updating event: ${event.eventId}',
          name: 'DatabaseService');

      final result = await db.update(
        'events',
        event.toMap(),
        where: 'event_id = ?',
        whereArgs: [event.eventId],
      );

      developer.log('Event updated with result: $result',
          name: 'DatabaseService');
      _logService.log('Event updated with result: $result',
          name: 'DatabaseService');

      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to update event: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to update event',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      _logService.log('Failed to update event',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> deleteEvent(int eventId) async {
    try {
      final db = await _db;
      developer.log('Deleting event: $eventId', name: 'DatabaseService');
      final result = await db.delete(
        'events',
        where: 'event_id = ?',
        whereArgs: [eventId],
      );
      developer.log('Event deleted with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to delete event: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to delete event',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<List<Event>> getAllEvents() async {
    try {
      final db = await _db;
      developer.log('Fetching all events', name: 'DatabaseService');
      final List<Map<String, dynamic>> maps = await db.query(
        'events',
        orderBy: 'event_date DESC', // Order by event date in descending order
      );
      developer.log('Retrieved ${maps.length} events', name: 'DatabaseService');
      return List.generate(maps.length, (i) {
        return Event.fromMap(maps[i]);
      });
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get all events: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get all events',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Receipt methods
  Future<int> insertCommonReceipt(CommonReceipt receipt) async {
    try {
      final db = await _db;
      developer.log('Inserting common receipt for family: ${receipt.familyId}',
          name: 'DatabaseService');
      final result = await db.insert('common_receipt', receipt.toMap());
      developer.log('Common receipt inserted successfully with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to insert common receipt: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to insert common receipt',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> insertMemberReceipt(MemberReceipt receipt) async {
    try {
      final db = await _db;
      developer.log('Inserting member receipt', name: 'DatabaseService');
      final result = await db.insert('member_receipts', receipt.toMap());
      developer.log('Member receipt inserted successfully with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to insert member receipt: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to insert member receipt',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Expense methods
  Future<int> insertExpense(Expense expense) async {
    try {
      final db = await _db;
      developer.log('Inserting expense: ${expense.description}',
          name: 'DatabaseService');
      final result = await db.insert('expenses', expense.toMap());
      developer.log('Expense inserted successfully with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to insert expense: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to insert expense',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> updateExpense(Expense expense) async {
    try {
      final db = await _db;
      developer.log(
          'Updating expense: ${expense.description} (ID: ${expense.expenseId})',
          name: 'DatabaseService');
      final result = await db.update(
        'expenses',
        expense.toMap(),
        where: 'expense_id = ?',
        whereArgs: [expense.expenseId],
      );
      developer.log('Expense updated successfully with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to update expense: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to update expense',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> deleteExpense(int expenseId) async {
    try {
      final db = await _db;
      developer.log('Deleting expense with ID: $expenseId',
          name: 'DatabaseService');
      final result = await db.delete(
        'expenses',
        where: 'expense_id = ?',
        whereArgs: [expenseId],
      );
      developer.log('Expense deleted successfully with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to delete expense: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to delete expense',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<List<Expense>> getExpensesByDate(DateTime date) async {
    try {
      final db = await _db;
      final dateStr = date.toIso8601String().split('T')[0];
      developer.log('Fetching expenses for date: $dateStr',
          name: 'DatabaseService');

      final List<Map<String, dynamic>> maps = await db.query(
        'expenses',
        where: "date(date) = ?",
        whereArgs: [dateStr],
      );
      developer.log('Retrieved ${maps.length} expenses for date: $dateStr',
          name: 'DatabaseService');

      return List.generate(maps.length, (i) {
        return Expense.fromMap(maps[i]);
      });
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get expenses by date: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get expenses by date',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Method to update family debt (positive delta increases debt, negative decreases)
  Future<void> updateFamilyDebt(String familyId, double amountDelta) async {
    try {
      final db = await _db;
      developer.log('Updating debt for family $familyId by $amountDelta',
          name: 'DatabaseService');
      await db.rawUpdate(
        'UPDATE family SET debt = debt + ? WHERE family_id = ?',
        [amountDelta, familyId],
      );
      developer.log('Debt updated successfully for family $familyId',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to update debt for family $familyId: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to update family debt',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Method to update family reg_debt (registration debt - original Previous Debt amount)
  Future<void> updateFamilyRegDebt(String familyId, double newRegDebt) async {
    try {
      final db = await _db;
      developer.log('Updating reg_debt for family $familyId to $newRegDebt',
          name: 'DatabaseService');
      await db.rawUpdate(
        'UPDATE family SET reg_debt = ? WHERE family_id = ?',
        [newRegDebt, familyId],
      );
      developer.log('Reg debt updated successfully for family $familyId',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log(
            'ERROR: Failed to update reg_debt for family $familyId: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to update family reg_debt',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Report methods
  Future<Map<String, dynamic>> getDailyTransactions(DateTime date) async {
    try {
      final db = await _db;
      final dateStr = date.toIso8601String().split('T')[0];
      developer.log('Fetching daily transactions for date: $dateStr',
          name: 'DatabaseService');

      // Fetch common receipts
      final commonReceipts = await db.query(
        'common_receipt',
        where: "date(date) = ?",
        whereArgs: [dateStr],
      );

      // Fetch member receipts
      final memberReceipts = await db.query(
        'member_receipts',
        where: "date(date) = ?",
        whereArgs: [dateStr],
      );

      // Fetch expenses
      final expenses = await db.query(
        'expenses',
        where: "date(date) = ?",
        whereArgs: [dateStr],
      );

      developer.log(
          'Retrieved ${commonReceipts.length} common, ${memberReceipts.length} member receipts, ${expenses.length} expenses for $dateStr',
          name: 'DatabaseService');

      return {
        'common_receipts':
            commonReceipts.map((m) => CommonReceipt.fromMap(m)).toList(),
        'member_receipts':
            memberReceipts.map((m) => MemberReceipt.fromMap(m)).toList(),
        'expenses': expenses.map((m) => Expense.fromMap(m)).toList(),
      };
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get daily transactions for $date: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get daily transactions',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getMonthlySummary(int year, int month) async {
    try {
      final db = await _db;
      // Format month with leading zero if needed
      final monthStr = month.toString().padLeft(2, '0');
      final yearMonthStr = '$year-$monthStr';
      developer.log('Fetching monthly summary for: $yearMonthStr',
          name: 'DatabaseService');

      // Calculate total income (common + member receipts)
      double totalIncome = 0;
      final commonIncomeResult = await db.rawQuery(
        'SELECT SUM(amount) as total FROM common_receipt WHERE strftime("%Y-%m", date) = ?',
        [yearMonthStr],
      );
      if (commonIncomeResult.isNotEmpty &&
          commonIncomeResult.first['total'] != null) {
        totalIncome += (commonIncomeResult.first['total'] as num).toDouble();
      }

      final memberIncomeResult = await db.rawQuery(
        'SELECT SUM(amount) as total FROM member_receipts WHERE strftime("%Y-%m", date) = ?',
        [yearMonthStr],
      );
      if (memberIncomeResult.isNotEmpty &&
          memberIncomeResult.first['total'] != null) {
        totalIncome += (memberIncomeResult.first['total'] as num).toDouble();
      }

      // Calculate total expenses
      double totalExpenses = 0;
      final expenseResult = await db.rawQuery(
        'SELECT SUM(amount) as total FROM expenses WHERE strftime("%Y-%m", date) = ?',
        [yearMonthStr],
      );
      if (expenseResult.isNotEmpty && expenseResult.first['total'] != null) {
        totalExpenses = (expenseResult.first['total'] as num).toDouble();
      }

      developer.log(
          'Monthly summary for $yearMonthStr: Income=$totalIncome, Expenses=$totalExpenses',
          name: 'DatabaseService');

      return {
        'totalIncome': totalIncome,
        'totalExpenses': totalExpenses,
        'netDifference': totalIncome - totalExpenses,
      };
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log(
            'ERROR: Failed to get monthly summary for $year-$month: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get monthly summary',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getDetailedMonthlySummary(
      int year, int month) async {
    try {
      final db = await _db;
      final monthStr = month.toString().padLeft(2, '0');
      final yearMonthStr = '$year-$monthStr';
      developer.log('Fetching detailed monthly summary for: $yearMonthStr',
          name: 'DatabaseService');

      // Get previous month's balance (last day of previous month)
      DateTime firstDayOfCurrentMonth = DateTime(year, month, 1);
      DateTime lastDayOfPreviousMonth =
          firstDayOfCurrentMonth.subtract(const Duration(days: 1));
      String previousMonthLastDayStr =
          lastDayOfPreviousMonth.toIso8601String().split('T')[0];

      double previousMonthBalance = 0.0;
      final previousMonthResult = await db.query(
        'daily_summary',
        columns: ['net_balance'],
        where: "date(date) = ?",
        whereArgs: [previousMonthLastDayStr],
        limit: 1,
      );

      if (previousMonthResult.isNotEmpty &&
          previousMonthResult.first['net_balance'] != null) {
        previousMonthBalance =
            (previousMonthResult.first['net_balance'] as num).toDouble();
      } else {
        // If no record for exactly the last day, try to get the latest entry before the current month
        final latestEntryResult = await db.query(
          'daily_summary',
          columns: ['net_balance'],
          where: "date(date) < ?",
          whereArgs: ['$year-$monthStr-01'],
          orderBy: 'date DESC',
          limit: 1,
        );

        if (latestEntryResult.isNotEmpty &&
            latestEntryResult.first['net_balance'] != null) {
          previousMonthBalance =
              (latestEntryResult.first['net_balance'] as num).toDouble();
        }
      }

      developer.log('Previous month balance: $previousMonthBalance',
          name: 'DatabaseService');

      // Get all income, including common receipts (missed in the original query)
      final commonIncomeResult = await db.rawQuery('''
        SELECT event_name, SUM(amount) as total_amount
        FROM common_receipt
        WHERE strftime("%Y-%m", date) = ?
        GROUP BY event_name
      ''', [yearMonthStr]);

      // Initialize eventIncome map
      Map<String, double> eventIncome = {};

      // Process common receipts by event
      for (var row in commonIncomeResult) {
        String eventName = (row['event_name'] as String?) ?? 'Miscellaneous';
        double amount = (row['total_amount'] as num).toDouble();
        // Add directly with the event name, account for existing entries
        eventIncome[eventName] = (eventIncome[eventName] ?? 0) + amount;
      }

      // Get event-wise income totals
      final eventIncomeResult = await db.rawQuery('''
        SELECT event_name, SUM(amount) as total_amount
        FROM member_receipts
        WHERE strftime("%Y-%m", date) = ?
        GROUP BY event_name
      ''', [yearMonthStr]);

      // Add member receipts to the eventIncome map
      for (var row in eventIncomeResult) {
        eventIncome[row['event_name'] as String] =
            (row['total_amount'] as num).toDouble();
      }

      // Get description-wise expense totals
      final expenseResult = await db.rawQuery('''
        SELECT description, SUM(amount) as total_amount
        FROM expenses
        WHERE strftime("%Y-%m", date) = ?
        GROUP BY description
      ''', [yearMonthStr]);

      Map<String, double> expenseByDescription = {};
      for (var row in expenseResult) {
        expenseByDescription[row['description'] as String] =
            (row['total_amount'] as num).toDouble();
      }

      // Calculate total income and expenses
      double totalIncome =
          eventIncome.values.fold(0, (sum, amount) => sum + amount);
      double totalExpenses =
          expenseByDescription.values.fold(0, (sum, amount) => sum + amount);

      // Calculate total balance including previous month's balance
      double totalBalance = previousMonthBalance + totalIncome;
      double endingBalance = totalBalance - totalExpenses;

      return {
        'eventIncome': eventIncome,
        'expenseByDescription': expenseByDescription,
        'totalIncome': totalIncome,
        'totalExpenses': totalExpenses,
        'previousMonthBalance': previousMonthBalance,
        'totalBalance': totalBalance,
        'endingBalance': endingBalance,
        'netDifference': totalIncome - totalExpenses,
      };
    } catch (e, stackTrace) {
      if (kDebugMode) {
        developer.log(
            'ERROR: Failed to get detailed monthly summary for $year-$month: $e',
            name: 'DatabaseService');
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      }
      developer.log('Failed to get detailed monthly summary',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Get yearly summary report
  Future<Map<String, dynamic>> getYearlySummary(int year) async {
    try {
      final db = await _db;
      developer.log('Fetching yearly summary for: $year',
          name: 'DatabaseService');
      _logService.log('Fetching yearly summary for: $year',
          name: 'DatabaseService');

      // Calculate previous year ending balance
      DateTime lastDayOfPreviousYear =
          DateTime(year, 1, 1).subtract(const Duration(days: 1));
      String previousYearLastDayStr =
          lastDayOfPreviousYear.toIso8601String().split('T')[0];

      double previousYearBalance = 0.0;
      final previousYearResult = await db.query(
        'daily_summary',
        columns: ['net_balance'],
        where: "date(date) = ?",
        whereArgs: [previousYearLastDayStr],
        limit: 1,
      );

      if (previousYearResult.isNotEmpty &&
          previousYearResult.first['net_balance'] != null) {
        previousYearBalance =
            (previousYearResult.first['net_balance'] as num).toDouble();
      } else {
        // If no record for exactly the last day of previous year, try to get the latest entry before current year
        final latestEntryResult = await db.query(
          'daily_summary',
          columns: ['net_balance'],
          where: "date(date) < ?",
          whereArgs: ['$year-01-01'],
          orderBy: 'date DESC',
          limit: 1,
        );

        if (latestEntryResult.isNotEmpty &&
            latestEntryResult.first['net_balance'] != null) {
          previousYearBalance =
              (latestEntryResult.first['net_balance'] as num).toDouble();
        }
      }

      developer.log('Previous year ending balance: $previousYearBalance',
          name: 'DatabaseService');
      _logService.log('Previous year ending balance: $previousYearBalance',
          name: 'DatabaseService');

      // Get income by event for the year
      final eventIncomeResult = await db.rawQuery('''
        SELECT event_name, SUM(amount) as total_amount
        FROM member_receipts
        WHERE strftime("%Y", date) = ?
        GROUP BY event_name
      ''', [year.toString()]);

      Map<String, double> eventIncome = {};
      for (var row in eventIncomeResult) {
        eventIncome[row['event_name'] as String] =
            (row['total_amount'] as num).toDouble();
      }

      // Get common receipts by event name for the year
      final commonIncomeResult = await db.rawQuery('''
        SELECT event_name, SUM(amount) as total_amount
        FROM common_receipt
        WHERE strftime("%Y", date) = ?
        GROUP BY event_name
      ''', [year.toString()]);

      // Process common receipts by event
      for (var row in commonIncomeResult) {
        String eventName = (row['event_name'] as String?) ?? 'Miscellaneous';
        double amount = (row['total_amount'] as num).toDouble();
        // Add directly with the event name (without prefix)
        eventIncome[eventName] = (eventIncome[eventName] ?? 0) + amount;
      }

      // Get expenses by month
      Map<String, double> expensesByMonth = {};
      for (int month = 1; month <= 12; month++) {
        final monthStr = month.toString().padLeft(2, '0');
        final yearMonthStr = '$year-$monthStr';

        final monthlyExpenseResult = await db.rawQuery('''
          SELECT SUM(amount) as total_amount
          FROM expenses
          WHERE strftime("%Y-%m", date) = ?
        ''', [yearMonthStr]);

        if (monthlyExpenseResult.isNotEmpty &&
            monthlyExpenseResult.first['total_amount'] != null) {
          final monthName = _getMonthName(month);
          expensesByMonth[monthName] =
              (monthlyExpenseResult.first['total_amount'] as num).toDouble();
        }
      }

      // Get expenses by category for the year
      final expensesByCategoryResult = await db.rawQuery('''
        SELECT description, SUM(amount) as total_amount
        FROM expenses
        WHERE strftime("%Y", date) = ?
        GROUP BY description
      ''', [year.toString()]);

      Map<String, double> expensesByCategory = {};
      for (var row in expensesByCategoryResult) {
        expensesByCategory[row['description'] as String] =
            (row['total_amount'] as num).toDouble();
      }

      // Calculate total income and expenses
      double totalIncome =
          eventIncome.values.fold(0, (sum, amount) => sum + amount);
      double totalExpenses =
          expensesByCategory.values.fold(0, (sum, amount) => sum + amount);

      // Calculate ending balance
      double endingBalance = previousYearBalance + totalIncome - totalExpenses;

      return {
        'year': year,
        'startingBalance': previousYearBalance,
        'endingBalance': endingBalance,
        'totalIncome': totalIncome,
        'totalExpenses': totalExpenses,
        'netDifference': totalIncome - totalExpenses,
        'eventIncome': eventIncome,
        'expensesByMonth': expensesByMonth,
        'expensesByCategory': expensesByCategory,
      };
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get yearly summary for $year: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get yearly summary',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      _logService.log('Failed to get yearly summary',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Helper method to get month name from month number
  String _getMonthName(int month) {
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return monthNames[month - 1];
  }

  // Calculate and update daily summary
  Future<bool> updateDailySummary(DateTime date) async {
    try {
      return await _synchronized(() async {
        final db = await _db;
        final dateStr = date.toIso8601String().split('T')[0];
        developer.log('Updating daily summary for date: $dateStr',
            name: 'DatabaseService');

        // Get all receipts and expenses for the day
        final dailyData = await getDailyTransactions(date);

        // Calculate total incoming
        double totalIncoming = 0;
        for (CommonReceipt receipt
            in dailyData['common_receipts'] as List<CommonReceipt>) {
          totalIncoming += receipt.amount;
        }
        for (MemberReceipt receipt
            in dailyData['member_receipts'] as List<MemberReceipt>) {
          totalIncoming += receipt.amount;
        }

        // Calculate total expenses
        double totalExpense = 0;
        for (Expense expense in dailyData['expenses'] as List<Expense>) {
          totalExpense += expense.amount;
        }

        // Calculate difference for today
        final difference = totalIncoming - totalExpense;

        // Get previous day's net balance
        final previousDay = date.subtract(const Duration(days: 1));
        final previousDateStr = previousDay.toIso8601String().split('T')[0];

        double previousNetBalance = 0;
        final previousBalanceResult = await db.query(
          'daily_summary',
          columns: ['net_balance'],
          where: "date(date) = ?",
          whereArgs: [previousDateStr],
          limit: 1,
        );

        if (previousBalanceResult.isNotEmpty) {
          previousNetBalance =
              (previousBalanceResult.first['net_balance'] as num).toDouble();
        } else {
          // If no previous day, try to get the latest entry before today
          final latestEntryResult = await db.query(
            'daily_summary',
            columns: ['net_balance'],
            where: "date(date) < ?",
            whereArgs: [dateStr],
            orderBy: 'date DESC',
            limit: 1,
          );

          if (latestEntryResult.isNotEmpty) {
            previousNetBalance =
                (latestEntryResult.first['net_balance'] as num).toDouble();
          }
          // If no previous entry exists, net balance starts at 0
        }

        // Calculate new net balance
        final netBalance = previousNetBalance + difference;

        // Check if entry for this date exists
        final existingEntry = await db.query(
          'daily_summary',
          where: "date(date) = ?",
          whereArgs: [dateStr],
        );

        if (existingEntry.isEmpty) {
          // Insert new record (difference is a generated column)
          await db.insert('daily_summary', {
            'date': dateStr,
            'incoming': totalIncoming,
            'expense': totalExpense,
            'net_balance': netBalance,
          });
          developer.log('Inserted new daily summary for $dateStr',
              name: 'DatabaseService');
        } else {
          // Update existing record
          await db.update(
            'daily_summary',
            {
              'incoming': totalIncoming,
              'expense': totalExpense,
              'net_balance': netBalance,
            },
            where: "date(date) = ?",
            whereArgs: [dateStr],
          );
          developer.log('Updated daily summary for $dateStr',
              name: 'DatabaseService');
        }

        return true;
      });
    } catch (e, stackTrace) {
      if (kDebugMode) {
        developer.log(
            'ERROR: Failed to update daily summary for ${date.toIso8601String()}: $e',
            name: 'DatabaseService');
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      }
      developer.log('Failed to update daily summary',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      return false;
    }
  }

  // Get daily summary for a specific date
  Future<Map<String, dynamic>?> getDailySummary(DateTime date) async {
    try {
      final db = await _db;
      final dateStr = date.toIso8601String().split('T')[0];

      final result = await db.query(
        'daily_summary',
        where: "date(date) = ?",
        whereArgs: [dateStr],
      );

      if (result.isEmpty) {
        return null;
      }

      return result.first;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get daily summary: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get daily summary',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Add this method to debug daily summary issues
  Future<List<Map<String, dynamic>>> dumpDailySummaryTable() async {
    try {
      final db = await _db;
      final result =
          await db.query('daily_summary', orderBy: 'date DESC', limit: 10);

      // Debug print for easy verification
      if (kDebugMode) {
        developer.log('----- DAILY SUMMARY TABLE (LAST 10 RECORDS) -----',
            name: 'DatabaseService');
      }
      for (var row in result) {
        final date = row['date'] as String;
        final incoming = (row['incoming'] as num).toDouble();
        final expense = (row['expense'] as num).toDouble();
        // Calculate difference instead of reading from database since it's a generated column
        final difference = incoming - expense;
        final netBalance = (row['net_balance'] as num).toDouble();

        if (kDebugMode) {
          developer.log(
              'Date: $date, Incoming: $incoming, Expense: $expense, Diff: $difference, Balance: $netBalance',
              name: 'DatabaseService');
        }
      }
      if (kDebugMode) {
        developer.log('-----------------------------------------------',
            name: 'DatabaseService');
      }

      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to dump daily summary table: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to dump daily summary table',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getDateRangeSummary(
      DateTime startDate, DateTime endDate) async {
    try {
      final db = await _db;
      final startDateStr = startDate.toIso8601String().split('T')[0];
      final endDateStr = endDate.toIso8601String().split('T')[0];
      developer.log(
          'Fetching date range summary from $startDateStr to $endDateStr',
          name: 'DatabaseService');

      // Get all income, including common receipts
      final commonIncomeResult = await db.rawQuery('''
        SELECT event_name, SUM(amount) as total_amount
        FROM common_receipt
        WHERE date BETWEEN ? AND ?
        GROUP BY event_name
      ''', [startDateStr, endDateStr]);

      // Get event-wise income totals
      final eventIncomeResult = await db.rawQuery('''
        SELECT event_name, SUM(amount) as total_amount
        FROM member_receipts
        WHERE date BETWEEN ? AND ?
        GROUP BY event_name
      ''', [startDateStr, endDateStr]);

      Map<String, double> eventIncome = {};

      // Add member receipts to the eventIncome map
      for (var row in eventIncomeResult) {
        eventIncome[row['event_name'] as String] =
            (row['total_amount'] as num).toDouble();
      }

      // Process common receipts by event
      for (var row in commonIncomeResult) {
        String eventName = (row['event_name'] as String?) ?? 'Miscellaneous';
        double amount = (row['total_amount'] as num).toDouble();
        // Add directly with the event name (without prefix)
        eventIncome[eventName] = (eventIncome[eventName] ?? 0) + amount;
      }

      // Get description-wise expense totals
      final expenseResult = await db.rawQuery('''
        SELECT description, SUM(amount) as total_amount
        FROM expenses
        WHERE date BETWEEN ? AND ?
        GROUP BY description
      ''', [startDateStr, endDateStr]);

      Map<String, double> expenseByDescription = {};
      for (var row in expenseResult) {
        expenseByDescription[row['description'] as String] =
            (row['total_amount'] as num).toDouble();
      }

      // Calculate total income and expenses
      double totalIncome =
          eventIncome.values.fold(0, (sum, amount) => sum + amount);
      double totalExpenses =
          expenseByDescription.values.fold(0, (sum, amount) => sum + amount);

      // Get the balance at the start of the range
      double startingBalance = 0.0;
      final startBalanceResult = await db.query(
        'daily_summary',
        columns: ['net_balance'],
        where: "date(date) <= ?",
        whereArgs: [startDateStr],
        orderBy: 'date DESC',
        limit: 1,
      );

      if (startBalanceResult.isNotEmpty &&
          startBalanceResult.first['net_balance'] != null) {
        startingBalance =
            (startBalanceResult.first['net_balance'] as num).toDouble();
      }

      // Calculate ending balance
      double endingBalance = startingBalance + totalIncome - totalExpenses;

      return {
        'eventIncome': eventIncome,
        'expenseByDescription': expenseByDescription,
        'totalIncome': totalIncome,
        'totalExpenses': totalExpenses,
        'startingBalance': startingBalance,
        'endingBalance': endingBalance,
        'netDifference': totalIncome - totalExpenses,
      };
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get date range summary: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get date range summary',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Dashboard Statistics Methods
  Future<int> getTotalFamiliesCount() async {
    try {
      final db = await _db;
      developer.log('Fetching total number of families',
          name: 'DatabaseService');
      final result = await db.rawQuery('SELECT COUNT(*) as count FROM family');
      final count = Sqflite.firstIntValue(result) ?? 0;
      developer.log('Total families count: $count', name: 'DatabaseService');
      return count;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get total families count: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get total families count',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      return 0; // Return 0 on error
    }
  }

  Future<int> getTotalMembersCount() async {
    try {
      final db = await _db;
      developer.log('Fetching total number of members',
          name: 'DatabaseService');

      // Count both family heads and members
      final familyHeadsResult =
          await db.rawQuery('SELECT COUNT(*) as count FROM family');
      final familyHeadsCount = Sqflite.firstIntValue(familyHeadsResult) ?? 0;

      final membersResult =
          await db.rawQuery('SELECT COUNT(*) as count FROM member');
      final membersCount = Sqflite.firstIntValue(membersResult) ?? 0;

      // Combine the counts
      final totalCount = familyHeadsCount + membersCount;

      developer.log(
          'Total members count: $totalCount (Heads: $familyHeadsCount, Members: $membersCount)',
          name: 'DatabaseService');
      return totalCount;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get total members count: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get total members count',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      return 0; // Return 0 on error
    }
  }

  Future<double> getTotalIncome() async {
    try {
      final db = await _db;
      developer.log('Calculating total income', name: 'DatabaseService');

      // Sum from common receipts
      final commonResult =
          await db.rawQuery('SELECT SUM(amount) as total FROM common_receipt');
      final commonTotal = commonResult.first['total'] as num? ?? 0;

      // Sum from member receipts
      final memberResult =
          await db.rawQuery('SELECT SUM(amount) as total FROM member_receipts');
      final memberTotal = memberResult.first['total'] as num? ?? 0;

      final totalIncome = (commonTotal + memberTotal).toDouble();
      developer.log('Total income: $totalIncome', name: 'DatabaseService');
      return totalIncome;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to calculate total income: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to calculate total income',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      return 0.0; // Return 0 on error
    }
  }

  Future<double> getPendingPayments() async {
    try {
      final db = await _db;
      developer.log('Calculating pending payments', name: 'DatabaseService');

      // Get the sum of family debts
      final debtResult =
          await db.rawQuery('SELECT SUM(debt) as total FROM family');
      final debtTotal = debtResult.first['total'] as num? ?? 0;

      // Return only the sum of debt from family table
      final totalPending = debtTotal.toDouble();
      developer.log('Total pending payments (family debt only): $totalPending',
          name: 'DatabaseService');
      return totalPending;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to calculate pending payments: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to calculate pending payments',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      return 0.0; // Return 0 on error
    }
  }

  // Delete member
  Future<int> deleteMember(int memberId) async {
    try {
      final db = await _db;
      developer.log('Deleting member with ID: $memberId',
          name: 'DatabaseService');
      final result = await db.delete(
        'member',
        where: 'member_id = ?',
        whereArgs: [memberId],
      );
      developer.log('Member deleted with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to delete member: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to delete member',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Event family participation
  Future<int> insertEventParticipation(EventParticipation participation) async {
    try {
      final db = await _db;
      developer.log(
          'Inserting event participation for event: ${participation.eventId}, family: ${participation.familyId}',
          name: 'DatabaseService');
      final result =
          await db.insert('event_participation', participation.toMap());
      developer.log('Event participation inserted with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to insert event participation: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to insert event participation',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<int> deleteEventParticipation(int eventId, String familyId) async {
    try {
      final db = await _db;
      developer.log(
          'Deleting event participation for event: $eventId, family: $familyId',
          name: 'DatabaseService');
      final result = await db.delete(
        'event_participation',
        where: 'event_id = ? AND family_id = ?',
        whereArgs: [eventId, familyId],
      );
      developer.log('Event participation deleted with result: $result',
          name: 'DatabaseService');
      _notifier.notifyDashboardUpdate(); // Notify dashboard
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to delete event participation: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to delete event participation',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Get family event transactions
  Future<List<Map<String, dynamic>>> getFamilyEventTransactions(
      String familyId) async {
    try {
      developer.log('Fetching event transactions for family: $familyId',
          name: 'DatabaseService');

      final db = await _db;

      // Query to get transactions with total, credit, and balance per event
      final query = '''
        SELECT 
          ea.event_id,
          ea.event_name,
          mr.date,
          mr.book_no,
          mr.leaf_no,
          e.cost_per_family AS total_amount,
          COALESCE(SUM(mr.amount), 0) AS credit_amount,
          (e.cost_per_family - COALESCE(SUM(mr.amount), 0)) AS balance
        FROM 
          event_assignment ea
        LEFT JOIN 
          events e ON ea.event_id = e.event_id
        LEFT JOIN 
          member_receipts mr ON ea.family_id = mr.family_id AND ea.event_id = mr.event_id
        WHERE 
          ea.family_id = ?
        GROUP BY 
          ea.event_id, ea.event_name
        ORDER BY 
          mr.date DESC, ea.event_name
      ''';

      final result = await db.rawQuery(query, [familyId]);

      developer.log(
          'Found ${result.length} event transactions for family: $familyId',
          name: 'DatabaseService');
      return result;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to fetch family event transactions: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to fetch family event transactions',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Method to get family detail data for the FamilyDetailScreen
  Future<Map<String, dynamic>> getFamilyDetailData(String familyId) async {
    try {
      final db = await database;

      // Get the family
      final List<Map<String, dynamic>> families = await db.query(
        'family',
        where: 'family_id = ?',
        whereArgs: [familyId],
      );

      if (families.isEmpty) {
        throw Exception('Family not found');
      }

      final family = families.first;

      // Get all paid events for this family
      final List<Map<String, dynamic>> paidEvents = await db.query(
        'member_receipts',
        where: 'family_id = ?',
        whereArgs: [familyId],
      );

      // Get all unpaid events for this family
      final List<Map<String, dynamic>> unpaidEvents = await db.rawQuery('''
        SELECT ea.*, e.cost_per_family, ea.remaining
        FROM event_assignment ea
        JOIN events e ON ea.event_id = e.event_id
        WHERE ea.family_id = ? AND ea.is_paid = 0
      ''', [familyId]);

      // Get family members
      final List<Map<String, dynamic>> members = await db.query(
        'member',
        where: 'family_id = ?',
        whereArgs: [familyId],
      );

      // Calculate totals
      double totalPaid = 0;
      for (var receipt in paidEvents) {
        totalPaid += receipt['amount'] as double;
      }

      double totalDue = 0;
      for (var event in unpaidEvents) {
        totalDue += event['cost_per_family'] as double;
      }

      double debt = family['debt'] as double? ?? 0.0;

      // Return the data in the format expected by FamilyDetailScreen
      return {
        'family': family,
        'members': members,
        'paidEvents': paidEvents,
        'unpaidEvents': unpaidEvents,
        'totalPaid': totalPaid,
        'totalDue': totalDue,
        'debt': debt,
        'netBalance': totalPaid - totalDue,
      };
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('Error loading family details: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Error loading family details',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getDetailedYearlySummary(int year) async {
    final db = await database;

    // Income by event from member_receipts
    final memberIncomeResult = await db.rawQuery('''
      SELECT event_name, SUM(amount) as total_amount
      FROM member_receipts
      WHERE strftime("%Y", date) = ?
      GROUP BY event_name
    ''', [year.toString()]);

    // Income by event from common_receipt
    final commonIncomeResult = await db.rawQuery('''
      SELECT event_name, SUM(amount) as total_amount
      FROM common_receipt
      WHERE strftime("%Y", date) = ?
      GROUP BY event_name
    ''', [year.toString()]);

    Map<String, double> eventIncome = {};
    for (var row in memberIncomeResult) {
      eventIncome[row['event_name'] as String] =
          (row['total_amount'] as num).toDouble();
    }
    for (var row in commonIncomeResult) {
      String eventName = (row['event_name'] as String?) ?? 'Miscellaneous';
      double amount = (row['total_amount'] as num).toDouble();
      eventIncome[eventName] = (eventIncome[eventName] ?? 0) + amount;
    }

    // Expenses by description
    final expenseResult = await db.rawQuery('''
      SELECT description, SUM(amount) as total_amount
      FROM expenses
      WHERE strftime("%Y", date) = ?
      GROUP BY description
    ''', [year.toString()]);

    Map<String, double> expenseByDescription = {};
    for (var row in expenseResult) {
      expenseByDescription[row['description'] as String] =
          (row['total_amount'] as num).toDouble();
    }

    double totalIncome =
        eventIncome.values.fold(0, (sum, amount) => sum + amount);
    double totalExpenses =
        expenseByDescription.values.fold(0, (sum, amount) => sum + amount);

    return {
      'eventIncome': eventIncome,
      'expenseByDescription': expenseByDescription,
      'totalIncome': totalIncome,
      'totalExpenses': totalExpenses,
    };
  }

  Future<List<Map<String, dynamic>>> getFamilyCommonReceipts(
      String familyId) async {
    try {
      final db = await _db;
      developer.log('Fetching common receipts for family: $familyId',
          name: 'DatabaseService');

      final List<Map<String, dynamic>> receipts = await db.query(
        'common_receipt',
        where: 'family_id = ?',
        whereArgs: [familyId],
        orderBy: 'date ASC',
      );

      developer.log('Retrieved ${receipts.length} common receipts',
          name: 'DatabaseService');
      return receipts;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get common receipts: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to get common receipts for family: $familyId',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getFamilyMemberReceipts(
      String familyId) async {
    try {
      final db = await _db;
      return await db.query(
        'member_receipts',
        where: 'family_id = ?',
        whereArgs: [familyId],
        orderBy: 'event_id ASC, date ASC, receipt_id ASC',
      );
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to get member receipts: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      rethrow;
    }
  }

  // Add a method to reinitialize the database connection
  Future<Database> reinitializeDatabase() async {
    try {
      developer.log('Reinitializing database connection',
          name: 'DatabaseService');
      _logService.log('Reinitializing database connection',
          name: 'DatabaseService');

      // Close the existing connection if it's open
      final currentDb = await _db;
      if (currentDb.isOpen) {
        await currentDb.close();
        developer.log('Closed existing database connection',
            name: 'DatabaseService');
      }

      // Re-initialize the database
      _db = _initDb();
      final newDb = await _db;
      developer.log('Database connection successfully reinitialized',
          name: 'DatabaseService');
      _logService.log('Database connection successfully reinitialized',
          name: 'DatabaseService');

      return newDb;
    } catch (e, stackTrace) {
      if (kDebugMode)
        developer.log('ERROR: Failed to reinitialize database: $e',
            name: 'DatabaseService');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'DatabaseService');
      developer.log('Failed to reinitialize database',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      _logService.log('Failed to reinitialize database',
          name: 'DatabaseService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getAllCommonReceipts() async {
    try {
      final db = await _db;
      return await db.query(
        'common_receipt',
        where: 'family_id = ?',
        whereArgs: ['BANK'],
        orderBy: 'date DESC',
      );
    } catch (e) {
      if (kDebugMode)
        developer.log('Error getting all common receipts: $e',
            name: 'DatabaseService');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getCommonReceiptsByFamilyId(
      String familyId) async {
    try {
      final db = await _db;
      return await db.query(
        'common_receipt',
        where: 'family_id = ?',
        whereArgs: [familyId],
        orderBy: 'date DESC',
      );
    } catch (e) {
      if (kDebugMode)
        developer.log('Error getting common receipts for family: $e',
            name: 'DatabaseService');
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getAllExpenses() async {
    try {
      final db = await _db;
      return await db.query(
        'expenses',
        orderBy: 'date DESC',
      );
    } catch (e) {
      if (kDebugMode)
        developer.log('Error getting all expenses: $e',
            name: 'DatabaseService');
      rethrow;
    }
  }

  // Bank Monthly methods
  Future<Map<String, dynamic>?> getBankMonthlyData(
      DateTime date, String bank) async {
    try {
      final db = await _db;
      final yearMonth = '${date.year}-${date.month.toString().padLeft(2, '0')}';
      final tableName = bank == 'SBI' ? 'bank_monthly' : 'bank_monthly_coop';

      final List<Map<String, dynamic>> result = await db.query(
        tableName,
        where: 'date = ?',
        whereArgs: [yearMonth],
      );

      if (result.isEmpty) {
        return null;
      }
      return result.first;
    } catch (e) {
      developer.log('Error getting bank monthly data',
          name: 'DatabaseService', error: e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> getPreviousBankMonthlyData(
      DateTime date, String bank) async {
    try {
      final db = await _db;
      final tableName = bank == 'SBI' ? 'bank_monthly' : 'bank_monthly_coop';

      // Search up to 20 months back
      for (int i = 1; i <= 20; i++) {
        DateTime previousMonth = DateTime(date.year, date.month - i, 1);
        String previousYearMonth =
            '${previousMonth.year}-${previousMonth.month.toString().padLeft(2, '0')}';

        final result = await db.query(
          tableName,
          where: 'date = ?',
          whereArgs: [previousYearMonth],
        );

        if (result.isNotEmpty) {
          return result.first;
        }
      }
      return null;
    } catch (e) {
      if (kDebugMode)
        developer.log('Error getting previous bank monthly data: $e',
            name: 'DatabaseService');
      rethrow;
    }
  }

  Future<void> updateBankMonthlyData(
      DateTime date, double amount, bool isDeposit, String bank) async {
    try {
      final db = await _db;
      String yearMonth =
          '${date.year}-${date.month.toString().padLeft(2, '0')}';
      final tableName = bank == 'SBI' ? 'bank_monthly' : 'bank_monthly_coop';

      // Check if data exists for current month
      final currentMonthData = await db.query(
        tableName,
        where: 'date = ?',
        whereArgs: [yearMonth],
      );

      if (currentMonthData.isEmpty) {
        // No data for current month, get previous month's data
        final previousData = await getPreviousBankMonthlyData(date, bank);
        double previousAmount =
            previousData?['current_amount'] as double? ?? 0.0;

        // Create new row with both initial and current amount set to previous amount
        await db.insert(tableName, {
          'date': yearMonth,
          'initial_amount': previousAmount,
          'current_amount': previousAmount + (isDeposit ? amount : -amount),
          'last_updated': DateTime.now().toIso8601String(),
        });
      } else {
        // Update existing row
        double currentAmount =
            currentMonthData.first['current_amount'] as double;
        await db.update(
          tableName,
          {
            'current_amount': currentAmount + (isDeposit ? amount : -amount),
            'last_updated': DateTime.now().toIso8601String(),
          },
          where: 'date = ?',
          whereArgs: [yearMonth],
        );
      }
    } catch (e) {
      if (kDebugMode)
        developer.log('Error updating bank monthly data: $e',
            name: 'DatabaseService');
      rethrow;
    }
  }

  // Check if bank_monthly table is empty
  Future<bool> isBankMonthlyEmpty(String bank) async {
    try {
      final db = await _db;
      final tableName = bank == 'SBI' ? 'bank_monthly' : 'bank_monthly_coop';
      final result =
          await db.rawQuery('SELECT COUNT(*) as count FROM $tableName');
      return result.first['count'] == 0;
    } catch (e) {
      developer.log('Error checking if bank_monthly is empty',
          name: 'DatabaseService', error: e);
      rethrow;
    }
  }

  // Set initial bank amount
  Future<void> setInitialBankAmount(double amount, String bank) async {
    try {
      final db = await _db;
      final now = DateTime.now();
      final yearMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final tableName = bank == 'SBI' ? 'bank_monthly' : 'bank_monthly_coop';

      await db.insert(tableName, {
        'date': yearMonth,
        'initial_amount': amount,
        'current_amount': amount,
        'last_updated': now.toIso8601String(),
      });
    } catch (e) {
      developer.log('Error setting initial bank amount',
          name: 'DatabaseService', error: e);
      rethrow;
    }
  }

  // Get current SBI bank balance
  Future<double> getCurrentSBIBalance() async {
    try {
      final db = await _db;
      final now = DateTime.now();
      final yearMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';

      final result = await db.query(
        'bank_monthly',
        where: 'date = ?',
        whereArgs: [yearMonth],
        orderBy: 'id DESC',
        limit: 1,
      );

      if (result.isEmpty) {
        return 0.0;
      }
      return result.first['current_amount'] as double;
    } catch (e) {
      developer.log('Error getting SBI balance',
          name: 'DatabaseService', error: e);
      rethrow;
    }
  }

  // Get current Cooperative bank balance
  Future<double> getCurrentCoopBalance() async {
    try {
      final db = await _db;
      final now = DateTime.now();
      final yearMonth = '${now.year}-${now.month.toString().padLeft(2, '0')}';

      final result = await db.query(
        'bank_monthly_coop',
        where: 'date = ?',
        whereArgs: [yearMonth],
        orderBy: 'id DESC',
        limit: 1,
      );

      if (result.isEmpty) {
        return 0.0;
      }
      return result.first['current_amount'] as double;
    } catch (e) {
      developer.log('Error getting Cooperative balance',
          name: 'DatabaseService', error: e);
      rethrow;
    }
  }

  // Get total bank balance (SBI + Cooperative)
  Future<double> getTotalBankBalance() async {
    try {
      final sbiBalance = await getCurrentSBIBalance();
      final coopBalance = await getCurrentCoopBalance();
      return sbiBalance + coopBalance;
    } catch (e) {
      if (kDebugMode)
        developer.log('Error getting total bank balance: $e',
            name: 'DatabaseService');
      return 0.0;
    }
  }

  // Block a family
  Future<void> blockFamily(String familyId) async {
    try {
      final db = await _db;
      await db.update(
        'family',
        {'blocked': 1},
        where: 'family_id = ?',
        whereArgs: [familyId],
      );

      // Log the action
      await db.insert('log', {
        'date': DateTime.now().toIso8601String(),
        'action': 'block_family',
        'details': 'Family $familyId has been blocked',
      });

      if (kDebugMode)
        developer.log('Family $familyId blocked successfully',
            name: 'DatabaseService');
    } catch (e) {
      if (kDebugMode)
        developer.log('Error blocking family: $e', name: 'DatabaseService');
      rethrow;
    }
  }

  // Unblock a family
  Future<void> unblockFamily(String familyId) async {
    try {
      final db = await _db;
      await db.update(
        'family',
        {'blocked': 0},
        where: 'family_id = ?',
        whereArgs: [familyId],
      );

      // Log the action
      await db.insert('log', {
        'date': DateTime.now().toIso8601String(),
        'action': 'unblock_family',
        'details': 'Family $familyId has been unblocked',
      });

      if (kDebugMode)
        developer.log('Family $familyId unblocked successfully',
            name: 'DatabaseService');
    } catch (e) {
      if (kDebugMode)
        developer.log('Error unblocking family: $e', name: 'DatabaseService');
      rethrow;
    }
  }

  // Check if a family is blocked
  Future<bool> isFamilyBlocked(String familyId) async {
    try {
      final db = await _db;
      final result = await db.query(
        'family',
        columns: ['blocked'],
        where: 'family_id = ?',
        whereArgs: [familyId],
      );

      if (result.isEmpty) {
        return false;
      }

      return (result.first['blocked'] as int) == 1;
    } catch (e) {
      if (kDebugMode)
        developer.log('Error checking if family is blocked: $e',
            name: 'DatabaseService');
      return false;
    }
  }

  Future<List<EventAssignment>> getEventAssignmentsByFamilyId(
      String familyId) async {
    try {
      final db = await _db;
      final List<Map<String, dynamic>> maps = await db.query(
        'event_assignment',
        where: 'family_id = ?',
        whereArgs: [familyId],
        orderBy: 'event_id DESC',
      );
      return List.generate(maps.length, (i) {
        return EventAssignment.fromMap(maps[i]);
      });
    } catch (e) {
      if (kDebugMode) {
        developer.log('ERROR: Failed to get event assignments: $e',
            name: 'DatabaseService');
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> getReceiptsByFamilyId(
      String familyId) async {
    try {
      final db = await _db;
      return await db.query(
        'member_receipts',
        where: 'family_id = ?',
        whereArgs: [familyId],
        orderBy: 'date DESC',
      );
    } catch (e) {
      if (kDebugMode) {
        developer.log('ERROR: Failed to get receipts: $e',
            name: 'DatabaseService');
      }
      rethrow;
    }
  }
}
