import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart';
import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;

    // Use a lock to prevent multiple simultaneous initializations
    await _lockOperation(() async {
      _database ??= await _initDatabase();
    });

    return _database!;
  }

  // Simple synchronization function
  Future<void> _lockOperation(Future<void> Function() fn) async {
    // Acquire lock
    final completer = Completer<void>();

    try {
      // Even in synchronized context, allow a brief delay to release any existing locks
      await Future.delayed(const Duration(milliseconds: 50));
      await fn();
      completer.complete();
    } catch (e, stack) {
      completer.completeError(e, stack);
    }

    return completer.future;
  }

  Future<Database> _initDatabase() async {
    try {
      // Initialize FFI for Windows
      sqfliteFfiInit();
      final databaseFactory = databaseFactoryFfi;

      final path =
          join(await databaseFactory.getDatabasesPath(), 'family_manager.db');

      if (kDebugMode) {
        developer.log('Initializing database at path: $path',
            name: 'DatabaseHelper');
      }

      return await databaseFactory.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 13,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
          onOpen: (db) async {
            // Enable foreign keys
            await db.execute('PRAGMA foreign_keys = ON');
            // Set journal mode to WAL for better concurrency
            await db.execute('PRAGMA journal_mode = WAL');
            // Set busy timeout to prevent immediate lock errors
            await db.execute('PRAGMA busy_timeout = 5000');

            // Ensure cheque_no columns exist for existing databases
            await _ensureChequeNoColumns(db);

            developer.log('Database opened with foreign keys enabled',
                name: 'DatabaseHelper');
          },
        ),
      );
    } catch (e, stackTrace) {
      if (kDebugMode) {
        developer.log('ERROR: Failed to initialize database: $e',
            name: 'DatabaseHelper');
        developer.log('Stack trace: $stackTrace', name: 'DatabaseHelper');
      }
      developer.log('Database initialization failed',
          name: 'DatabaseHelper', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    try {
      if (kDebugMode) {
        developer.log('Creating database tables for version $version',
            name: 'DatabaseHelper');
      }

      // Create family table
      developer.log('Creating family table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE family (
          family_id TEXT PRIMARY KEY,
          head_name TEXT NOT NULL,
          contact TEXT,
          address TEXT,
          job TEXT,
          gender TEXT,
          debt REAL DEFAULT 0,
          initial_debt REAL DEFAULT 0,
          reg_debt REAL DEFAULT 0,
          dob DATE,
          blood_group TEXT,
          education TEXT,
          unit TEXT,
          blocked INTEGER DEFAULT 0
        )
      ''');

      // Create member table
      developer.log('Creating member table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE member (
          member_id INTEGER PRIMARY KEY AUTOINCREMENT,
          family_id TEXT NOT NULL,
          member_name TEXT NOT NULL,
          gender TEXT,
          contact TEXT,
          job TEXT,
          relation TEXT,
          dob DATE,
          blood_group TEXT,
          education TEXT,
          FOREIGN KEY (family_id) REFERENCES family (family_id)
            ON DELETE CASCADE
            ON UPDATE CASCADE
        )
      ''');

      // Create common_receipt table
      developer.log('Creating common_receipt table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE common_receipt (
          receipt_id INTEGER PRIMARY KEY AUTOINCREMENT,
          family_id TEXT NOT NULL,
          payer_name TEXT,
          event_name TEXT,
          amount REAL NOT NULL,
          date DATE DEFAULT (DATE('now')),
          book_no TEXT NOT NULL,
          leaf_no TEXT NOT NULL,
          payment_mode TEXT NOT NULL DEFAULT 'Cash',
          cheque_no TEXT,
          FOREIGN KEY (family_id) REFERENCES family (family_id)
            ON DELETE CASCADE
            ON UPDATE CASCADE
        )
      ''');

      // Create member_receipts table
      developer.log('Creating member_receipts table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE member_receipts (
          receipt_id INTEGER PRIMARY KEY AUTOINCREMENT,
          family_id TEXT NOT NULL,
          family_name TEXT NOT NULL,
          member_name TEXT NOT NULL,
          event_id INTEGER NOT NULL,
          event_name TEXT NOT NULL,
          amount REAL NOT NULL,
          date DATE DEFAULT (DATE('now')),
          book_no TEXT NOT NULL,
          leaf_no TEXT NOT NULL,
          payment_mode TEXT NOT NULL DEFAULT 'Cash',
          FOREIGN KEY (family_id) REFERENCES family (family_id)
            ON DELETE CASCADE
            ON UPDATE CASCADE,
          FOREIGN KEY (event_id) REFERENCES events (event_id)
            ON DELETE CASCADE
            ON UPDATE CASCADE
        )
      ''');

      // Create events table
      developer.log('Creating events table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE events (
          event_id INTEGER PRIMARY KEY AUTOINCREMENT,
          event_name TEXT NOT NULL,
          event_date DATE NOT NULL,
          cost_per_family REAL NOT NULL,
          is_common_receipt_event INTEGER DEFAULT 0,
          converted INTEGER DEFAULT 0
        )
      ''');

      // Insert Previous Debt event if not exists
      await db.insert(
          'events',
          {
            'event_id': 0,
            'event_name': 'Previous Debt',
            'event_date': DateTime.now().toIso8601String(),
            'cost_per_family': 0,
            'is_common_receipt_event': 0,
            'converted': 0
          },
          conflictAlgorithm: ConflictAlgorithm.ignore);

      // Create event_assignment table
      developer.log('Creating event_assignment table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE event_assignment (
          assignment_id INTEGER PRIMARY KEY AUTOINCREMENT,
          family_id TEXT NOT NULL,
          event_id INTEGER NOT NULL,
          event_name TEXT NOT NULL,
          is_paid INTEGER DEFAULT 0,
          remaining REAL NOT NULL,
          is_converted INTEGER DEFAULT 0,
          FOREIGN KEY (family_id) REFERENCES family (family_id)
            ON DELETE CASCADE
            ON UPDATE CASCADE,
          FOREIGN KEY (event_id) REFERENCES events (event_id)
            ON DELETE CASCADE
            ON UPDATE CASCADE
        )
      ''');

      // Create expenses table
      developer.log('Creating expenses table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE expenses (
          expense_id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          voucher_no TEXT NOT NULL,
          description TEXT NOT NULL,
          amount REAL NOT NULL,
          date DATE DEFAULT (DATE('now')),
          cheque_no TEXT
        )
      ''');

      // Create daily_summary table
      developer.log('Creating daily_summary table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE daily_summary (
          date DATE PRIMARY KEY,
          incoming REAL NOT NULL DEFAULT 0,
          expense REAL NOT NULL DEFAULT 0,
          difference REAL GENERATED ALWAYS AS (incoming - expense) STORED,
          net_balance REAL NOT NULL
        )
      ''');

      // Create bank_monthly table
      developer.log('Creating bank_monthly table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE bank_monthly (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT NOT NULL,
          initial_amount REAL NOT NULL,
          current_amount REAL NOT NULL,
          last_updated TEXT NOT NULL
        )
      ''');

      // Create bank_monthly_coop table
      await db.execute('''
        CREATE TABLE bank_monthly_coop (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT NOT NULL,
          initial_amount REAL NOT NULL,
          current_amount REAL NOT NULL,
          last_updated TEXT NOT NULL
        )
      ''');

      // Create monthly_summary table
      developer.log('Creating monthly_summary table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE monthly_summary (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          year INTEGER NOT NULL,
          month INTEGER NOT NULL,
          event_income TEXT NOT NULL,  -- JSON string of event category -> amount
          expense_by_description TEXT NOT NULL,  -- JSON string of description -> amount
          total_income REAL NOT NULL DEFAULT 0,
          previous_balance REAL NOT NULL DEFAULT 0,
          total_balance REAL NOT NULL DEFAULT 0,
          total_expenses REAL NOT NULL DEFAULT 0,
          ending_balance REAL NOT NULL DEFAULT 0,
          last_updated TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
          UNIQUE(year, month)
        )
      ''');

      // Create office_bearers table
      await db.execute('''
        CREATE TABLE office_bearers (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          position TEXT NOT NULL,
          name TEXT NOT NULL,
          phone TEXT,
          address TEXT,
          last_updated TEXT NOT NULL
        )
      ''');

      // Insert default office bearers data
      await _insertDefaultOfficeBearers(db);

      // Create indexes for better performance
      developer.log('Creating indexes', name: 'DatabaseHelper');
      await db.execute('CREATE INDEX idx_family_id ON member(family_id)');
      await db
          .execute('CREATE INDEX idx_event_id ON member_receipts(event_id)');
      await db.execute(
          'CREATE INDEX idx_family_event ON event_assignment(family_id, event_id)');
      await db.execute('CREATE INDEX idx_date ON daily_summary(date)');

      // Create log table for tracking system operations
      developer.log('Creating log table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE log (
          log_id INTEGER PRIMARY KEY AUTOINCREMENT,
          date TEXT NOT NULL,
          action TEXT NOT NULL,
          details TEXT,
          user_id TEXT
        )
      ''');

      // Create convert_history table for tracking event conversions
      developer.log('Creating convert_history table', name: 'DatabaseHelper');
      await db.execute('''
        CREATE TABLE convert_history (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          event_id INTEGER NOT NULL,
          event_name TEXT NOT NULL,
          creation_date TEXT NOT NULL,
          converted_date TEXT NOT NULL,
          FOREIGN KEY (event_id) REFERENCES events (event_id)
            ON DELETE CASCADE
            ON UPDATE CASCADE
        )
      ''');

      developer.log('Database created successfully', name: 'DatabaseHelper');
      if (kDebugMode) {
        developer.log('Database tables created successfully',
            name: 'DatabaseHelper');
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        developer.log('ERROR: Failed to create database tables: $e',
            name: 'DatabaseHelper');
        developer.log('Stack trace: $stackTrace', name: 'DatabaseHelper');
      }
      developer.log('Failed to create database tables',
          name: 'DatabaseHelper', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Helper method to insert default office bearers
  Future<void> _insertDefaultOfficeBearers(Database db) async {
    final defaultPositions = ['President', 'Secretary', 'Vice President'];

    for (final position in defaultPositions) {
      await db.insert(
          'office_bearers',
          {
            'position': position,
            'name': '',
            'phone': '',
            'address': '',
            'last_updated': DateTime.now().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    try {
      if (kDebugMode) {
        developer.log(
            'Upgrading database from version $oldVersion to $newVersion',
            name: 'DatabaseHelper');
      }

      if (oldVersion < 2) {
        // Add remaining column to event_assignment table
        await db.execute('''
          ALTER TABLE event_assignment 
          ADD COLUMN remaining REAL NOT NULL DEFAULT 0
        ''');

        // Initialize remaining column with cost_per_family for unpaid events
        await db.execute('''
          UPDATE event_assignment 
          SET remaining = (
            SELECT cost_per_family 
            FROM events 
            WHERE events.event_id = event_assignment.event_id
          )
          WHERE is_paid = 0
        ''');

        developer.log('Added remaining column to event_assignment table',
            name: 'DatabaseHelper');
      }

      if (oldVersion < 3) {
        // Add blood group and education columns to family table
        await db.execute('''
          ALTER TABLE family 
          ADD COLUMN blood_group TEXT
        ''');

        await db.execute('''
          ALTER TABLE family 
          ADD COLUMN education TEXT
        ''');

        // Add blood group and education columns to member table
        await db.execute('''
          ALTER TABLE member 
          ADD COLUMN blood_group TEXT
        ''');

        await db.execute('''
          ALTER TABLE member 
          ADD COLUMN education TEXT
        ''');

        developer.log(
            'Added blood_group and education columns to family and member tables',
            name: 'DatabaseHelper');
      }

      if (oldVersion < 4) {
        // For SQLite - we can't directly rename columns, so we need to:
        // 1. Create a new table with the desired schema
        // 2. Copy data from the old table
        // 3. Drop the old table
        // 4. Rename the new table to the original name

        // 1. Create new expenses table with 'name' instead of 'voucher_book_no'
        await db.execute('''
          CREATE TABLE expenses_new (
            expense_id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            voucher_no TEXT NOT NULL,
            description TEXT NOT NULL,
            amount REAL NOT NULL,
            date DATE DEFAULT (DATE('now'))
          )
        ''');

        // 2. Copy data from old table to new table
        await db.execute('''
          INSERT INTO expenses_new (expense_id, name, voucher_no, description, amount, date)
          SELECT expense_id, voucher_book_no, voucher_no, description, amount, date
          FROM expenses
        ''');

        // 3. Drop the old table
        await db.execute('DROP TABLE expenses');

        // 4. Rename the new table to the original name
        await db.execute('ALTER TABLE expenses_new RENAME TO expenses');

        developer.log(
            'Renamed voucher_book_no column to name in expenses table',
            name: 'DatabaseHelper');
      }

      if (oldVersion < 5) {
        // Add is_common_receipt_event column to events table
        await db.execute('''
          ALTER TABLE events 
          ADD COLUMN is_common_receipt_event INTEGER DEFAULT 0
        ''');

        developer.log('Added is_common_receipt_event column to events table',
            name: 'DatabaseHelper');
      }

      if (oldVersion < 6) {
        // Add initial_debt column to family table
        await db.execute('''
          ALTER TABLE family 
          ADD COLUMN initial_debt REAL DEFAULT 0
        ''');

        // Initialize initial_debt with current debt values
        await db.execute('''
          UPDATE family 
          SET initial_debt = debt
        ''');

        developer.log('Added initial_debt column to family table',
            name: 'DatabaseHelper');
      }

      // Check for version 7 update - Add log table
      if (oldVersion < 7) {
        // Create log table for tracking system operations
        await db.execute('''
          CREATE TABLE IF NOT EXISTS log (
            log_id INTEGER PRIMARY KEY AUTOINCREMENT,
            date TEXT NOT NULL,
            action TEXT NOT NULL,
            details TEXT,
            user_id TEXT
          )
        ''');

        developer.log('Added log table to database', name: 'DatabaseHelper');
      }

      // Check for version 8 update - Add is_converted column to event_assignment table
      if (oldVersion < 8) {
        // Add is_converted column to event_assignment table
        await db.execute('''
          ALTER TABLE event_assignment 
          ADD COLUMN is_converted INTEGER DEFAULT 0
        ''');

        developer.log('Added is_converted column to event_assignment table',
            name: 'DatabaseHelper');
      }

      if (oldVersion < 9) {
        // Add converted column to events table
        await db.execute('''
          ALTER TABLE events 
          ADD COLUMN converted INTEGER DEFAULT 0
        ''');

        developer.log('Added converted column to events table',
            name: 'DatabaseHelper');
      }

      if (oldVersion < 10) {
        // Add blocked column to family table
        await db.execute('''
          ALTER TABLE family 
          ADD COLUMN blocked INTEGER DEFAULT 0
        ''');

        developer.log('Added blocked column to family table',
            name: 'DatabaseHelper');
      }

      if (oldVersion < 11) {
        // Add cheque_no column to common_receipt table
        await db.execute('''
          ALTER TABLE common_receipt 
          ADD COLUMN cheque_no TEXT
        ''');

        // Add cheque_no column to expenses table
        await db.execute('''
          ALTER TABLE expenses 
          ADD COLUMN cheque_no TEXT
        ''');

        developer.log(
            'Added cheque_no columns to common_receipt and expenses tables',
            name: 'DatabaseHelper');
      }

      if (oldVersion < 12) {
        // Add convert_history table
        await db.execute('''
          CREATE TABLE convert_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            event_id INTEGER NOT NULL,
            event_name TEXT NOT NULL,
            creation_date TEXT NOT NULL,
            converted_date TEXT NOT NULL,
            FOREIGN KEY (event_id) REFERENCES events (event_id)
              ON DELETE CASCADE
              ON UPDATE CASCADE
          )
        ''');

        developer.log('Added convert_history table', name: 'DatabaseHelper');
      }

      if (oldVersion < 13) {
        // Add reg_debt column to family table
        await db.execute('''
          ALTER TABLE family 
          ADD COLUMN reg_debt REAL DEFAULT 0
        ''');

        // Initialize reg_debt with current debt values for existing families
        await db.execute('''
          UPDATE family 
          SET reg_debt = debt
        ''');

        developer.log('Added reg_debt column to family table',
            name: 'DatabaseHelper');
      }

      developer.log('Database upgrade completed successfully',
          name: 'DatabaseHelper');
    } catch (e, stackTrace) {
      if (kDebugMode) {
        developer.log('ERROR: Failed to upgrade database: $e',
            name: 'DatabaseHelper');
        developer.log('Stack trace: $stackTrace', name: 'DatabaseHelper');
      }
      developer.log('Failed to upgrade database',
          name: 'DatabaseHelper', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Helper method to ensure cheque_no columns exist
  Future<void> _ensureChequeNoColumns(Database db) async {
    try {
      // Check if cheque_no column exists in common_receipt table
      final result = await db.rawQuery("PRAGMA table_info(common_receipt)");
      bool chequeNoExists =
          result.any((column) => column['name'] == 'cheque_no');

      if (!chequeNoExists) {
        developer.log('Adding missing cheque_no column to common_receipt table',
            name: 'DatabaseHelper');
        await db
            .execute('ALTER TABLE common_receipt ADD COLUMN cheque_no TEXT');
      }

      // Check if cheque_no column exists in expenses table
      final expensesResult = await db.rawQuery("PRAGMA table_info(expenses)");
      bool expensesChequeNoExists =
          expensesResult.any((column) => column['name'] == 'cheque_no');

      if (!expensesChequeNoExists) {
        developer.log('Adding missing cheque_no column to expenses table',
            name: 'DatabaseHelper');
        await db.execute('ALTER TABLE expenses ADD COLUMN cheque_no TEXT');
      }

      developer.log('Cheque number columns verified/added successfully',
          name: 'DatabaseHelper');
    } catch (e) {
      developer.log('Error ensuring cheque_no columns: $e',
          name: 'DatabaseHelper');
      // Don't rethrow to prevent database initialization failure
    }
  }

  // Helper method to close the database
  Future<void> close() async {
    try {
      if (kDebugMode) {
        developer.log('Closing database connection', name: 'DatabaseHelper');
      }

      final db = await database;
      db.close();
      _database = null;

      developer.log('Database connection closed', name: 'DatabaseHelper');
    } catch (e, stackTrace) {
      if (kDebugMode) {
        developer.log('ERROR: Failed to close database: $e',
            name: 'DatabaseHelper');
        developer.log('Stack trace: $stackTrace', name: 'DatabaseHelper');
      }
      developer.log('Failed to close database',
          name: 'DatabaseHelper', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }
}
