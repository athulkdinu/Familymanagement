import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/database_service.dart';

class DatabaseProvider with ChangeNotifier {
  final _dbService = DatabaseService();
  List<Family> _families = [];
  List<Event> _events = [];
  bool _isLoading = false;
  String? _error;

  List<Family> get families => _families;
  List<Event> get events => _events;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadFamilies() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _families = await _dbService.getAllFamilies();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadEvents() async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      _events = await _dbService.getAllEvents();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<List<Member>> getMembersByFamily(String familyId) async {
    try {
      return await _dbService.getMembersByFamily(familyId);
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return [];
    }
  }

  Future<void> addFamily(Family family) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _dbService.insertFamily(family);
      await loadFamilies();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addMember(Member member) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _dbService.insertMember(member);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addEvent(Event event) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _dbService.insertEvent(event);
      await loadEvents();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addExpense(Expense expense) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _dbService.insertExpense(expense);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addCommonReceipt(CommonReceipt receipt) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _dbService.insertCommonReceipt(receipt);
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<String?> getDatabasePath() async {
    return await _dbService.databasePath;
  }
}
