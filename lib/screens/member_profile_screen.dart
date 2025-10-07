import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/printing/member_profile_print_service.dart';
import '../providers/language_provider.dart';
import '../utils/keyboard_navigation_helper.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class MemberProfileScreen extends StatefulWidget {
  final Family family;

  const MemberProfileScreen({super.key, required this.family});

  @override
  State<MemberProfileScreen> createState() => _MemberProfileScreenState();
}

class _MemberProfileScreenState extends State<MemberProfileScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final _keyboardHelper = KeyboardNavigationHelper();
  bool _isLoading = true;
  bool _isPrinting = false;
  List<Map<String, dynamic>> _eventTransactions = [];
  List<Map<String, dynamic>> _filteredTransactions = [];
  late Family _currentFamily; // Store the current family data

  // Cache formatted currency for better performance
  static final currencyFormat =
      NumberFormat.currency(symbol: '₹', decimalDigits: 2);

  // Translations map made static const for better performance
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'memberProfile': 'Member Profile',
      'transactions': 'Transactions',
      'records': 'records',
      'date': 'Date',
      'receipt': 'Receipt',
      'event': 'Event',
      'total': 'Total',
      'credit': 'Credit',
      'balance': 'Balance',
      'noTransactions': 'No transactions found for the selected criteria',
      'clearFilters': 'Clear Filters',
      'startDate': 'Start Date',
      'endDate': 'End Date',
      'filterByDate': 'Filter by Date',
      'voucherDetails': 'Voucher Details',
      'close': 'Close',
      'name': 'Name',
      'id': 'ID',
      'contact': 'Contact',
      'unit': 'Unit',
      'printProfile': 'Print Profile',
      'profileOpened': 'Member profile opened in browser',
      'noTransactionsToPrint': 'No transactions to print',
      'errorPrinting': 'Error printing',
      'previousDebt': 'Previous Debt'
    },
    'ml': {
      'memberProfile': 'പേരേട്',
      'transactions': 'ഇടപാടുകൾ',
      'records': 'രേഖകൾ',
      'date': 'തീയതി',
      'receipt': 'രസീത്',
      'event': 'ഇവന്റ്',
      'total': 'ആകെ',
      'credit': 'ക്രെഡിറ്റ്',
      'balance': 'ബാക്കി',
      'noTransactions':
          'തിരഞ്ഞെടുത്ത മാനദണ്ഡങ്ങൾക്ക് ഇടപാടുകളൊന്നും കണ്ടെത്തിയില്ല',
      'clearFilters': 'ഫിൽട്ടറുകൾ മായ്ക്കുക',
      'startDate': 'ആരംഭ തീയതി',
      'endDate': 'അവസാന തീയതി',
      'filterByDate': 'തീയതി പ്രകാരം ഫിൽട്ടർ ചെയ്യുക',
      'voucherDetails': 'വൗച്ചർ വിശദാംശങ്ങൾ',
      'close': 'അടയ്ക്കുക',
      'name': 'പേര്',
      'id': 'ഐഡി',
      'contact': 'കോൺടാക്റ്റ്',
      'unit': 'യൂണിറ്റ്',
      'printProfile': 'പ്രൊഫൈൽ പ്രിന്റ് ചെയ്യുക',
      'profileOpened': 'അംഗത്വ പ്രൊഫൈൽ ബ്രൗസറിൽ തുറന്നു',
      'noTransactionsToPrint': 'പ്രിന്റ് ചെയ്യാൻ ഇടപാടുകളൊന്നുമില്ല',
      'errorPrinting': 'പ്രിന്റ് ചെയ്യുന്നതിൽ പിശക്',
      'previousDebt': 'കുടിശ്ശിക'
    }
  };

  // Helper function to get translations
  String _translate(String key) {
    final languageProvider =
        Provider.of<LanguageProvider>(context, listen: false);
    return _translations[languageProvider.isEnglish ? 'en' : 'ml']?[key] ?? key;
  }

  // Date filter variables
  DateTime? _startDate;
  DateTime? _endDate;
  bool _showFilters = false;

  @override
  void initState() {
    super.initState();

    // Initialize keyboard navigation: 2 buttons (print, language toggle), 0 text fields
    _keyboardHelper.initialize(buttonCount: 2, textFieldCount: 0);

    // Initialize with the passed family data
    _currentFamily = widget.family;

    _loadFamilyEventData();
  }

  @override
  void dispose() {
    _keyboardHelper.dispose();
    super.dispose();
  }

  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Print button
        if (!_isPrinting) {
          _printMemberProfile();
        }
        break;
      case 1: // Language toggle button
        Provider.of<LanguageProvider>(context, listen: false).toggleLanguage();
        break;
    }
  }

  void _onTextFieldActivated(int index) {
    // No text fields to handle activation
  }

  void _onEscape() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _loadFamilyEventData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Refresh family data to get latest reg_debt
      await _refreshFamilyData();

      // Get all member receipts for this family (detailed payment history)
      final receipts = await _databaseService
          .getFamilyMemberReceipts(_currentFamily.familyId);

      // Group receipts by event
      Map<String, List<Map<String, dynamic>>> eventPayments = {};
      for (final tx in receipts) {
        final eventKey = (tx['event_id']?.toString() ?? tx['event_name'] ?? '');
        eventPayments.putIfAbsent(eventKey, () => []).add(tx);
      }

      // Fetch all event assignments for this family
      final db = await _databaseService.database;
      final eventAssignments = await db.query(
        'event_assignment',
        where: 'family_id = ?',
        whereArgs: [_currentFamily.familyId],
      );

      // Fetch all events for cost_per_family
      final allEvents = await db.query('events');
      final Map<int, double> eventCostMap = {
        for (var e in allEvents)
          (e['event_id'] as int): (e['cost_per_family'] is int
              ? (e['cost_per_family'] as int).toDouble()
              : (e['cost_per_family'] as double))
      };

      // NEW: Get convert_history to understand which events were converted
      final convertHistory = await db.query('convert_history');
      final Set<int> convertedEventIds = {
        for (var ch in convertHistory) ch['event_id'] as int
      };

      // For each event, build a running payment history
      final List<Map<String, dynamic>> paymentHistory = [];

      // --- Refactored: Merge Previous Debt payments and conversions, sort by date, and calculate running balance ---
      List<Map<String, dynamic>> prevDebtTransactions = [];
      double regDebt = _currentFamily.regDebt;
      double runningBalance = regDebt;
      // 1. Add an initial Previous Debt row if there are no payments
      final previousDebtPayments = eventPayments['0'] ?? [];
      if (previousDebtPayments.isEmpty && regDebt > 0) {
        prevDebtTransactions.add({
          'date': null,
          'book_no': '',
          'leaf_no': '',
          'event_name': 'Previous Debt',
          'type': 'debt',
          'total_amount': regDebt,
          'credit_amount': 0.0,
        });
      }
      // 2. Add all Previous Debt payments
      for (final payment in previousDebtPayments) {
        prevDebtTransactions.add({
          'date': payment['date'],
          'book_no': payment['book_no'],
          'leaf_no': payment['leaf_no'],
          'event_name': 'Previous Debt',
          'type': 'debt',
          'total_amount': runningBalance, // will be recalculated
          'credit_amount': (payment['credit_amount'] ?? payment['amount'] ?? 0)
                  is num
              ? (payment['credit_amount'] ?? payment['amount'] ?? 0).toDouble()
              : double.tryParse(
                      (payment['credit_amount'] ?? payment['amount'] ?? 0)
                          .toString()) ??
                  0,
        });
      }
      // 3. Add all conversion events as transactions
      for (final assignment in eventAssignments) {
        final eventId = assignment['event_id'] as int;
        if (eventId != 0 && convertedEventIds.contains(eventId)) {
          final remaining = assignment['remaining'] as double;
          final Map<String, dynamic> conversion = convertHistory.firstWhere(
            (ch) => ch['event_id'] == eventId,
            orElse: () => <String, dynamic>{},
          );
          String? conversionDate = conversion['converted_date'] as String?;
          String eventName =
              (assignment['event_name'] ?? '').toString() + ' converted';
          prevDebtTransactions.add({
            'date': conversionDate,
            'book_no': '',
            'leaf_no': '',
            'event_name': eventName,
            'type': 'conversion',
            'total_amount': remaining,
            'credit_amount': 0.0,
          });
        }
      }
      // 4. Sort all by date ascending (nulls first)
      prevDebtTransactions.sort((a, b) {
        final dateA = a['date'];
        final dateB = b['date'];
        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return -1;
        if (dateB == null) return 1;
        return DateTime.parse(dateA).compareTo(DateTime.parse(dateB));
      });
      // 5. Walk through and calculate running balance, add to paymentHistory
      runningBalance = regDebt;
      for (final tx in prevDebtTransactions) {
        double total = runningBalance;
        double credit = tx['credit_amount'] ?? 0.0;
        double add = 0.0;
        bool isConversion = tx['type'] == 'conversion';
        if (isConversion) {
          add = tx['total_amount'] ?? 0.0;
          runningBalance += add;
          total = add; // For conversion, show the amount added
        } else {
          runningBalance -= credit;
        }
        paymentHistory.add({
          'date': tx['date'],
          'book_no': tx['book_no'],
          'leaf_no': tx['leaf_no'],
          'event_name': tx['event_name'],
          'total_amount': total,
          'credit_amount': credit,
          'balance': isConversion
              ? null
              : runningBalance, // Blank balance for conversions
          'is_conversion': isConversion, // Flag to identify conversion rows
        });
      }

      // --- FINAL: Sort all transactions by date (descending, nulls last) ---
      paymentHistory.sort((a, b) {
        final dateA = a['date'];
        final dateB = b['date'];
        if (dateA == null && dateB == null) return 0;
        if (dateA == null) return 1; // Null dates go at the end
        if (dateB == null) return -1; // Null dates go at the end
        return DateTime.parse(dateB)
            .compareTo(DateTime.parse(dateA)); // Descending order
      });

      // --- Add regular event payments (excluding Previous Debt) ---
      for (final eventKey in eventPayments.keys) {
        if (eventKey == '0') continue; // Skip Previous Debt, already handled
        final payments = eventPayments[eventKey];
        if (payments == null || payments.isEmpty) continue;
        int eventId = int.tryParse(payments.first['event_id'].toString()) ?? 0;
        if (eventId == 0) continue; // Skip Previous Debt
        // NOTE: We no longer skip converted events - they should remain visible
        payments.sort((a, b) {
          final dateA = a['date'];
          final dateB = b['date'];
          if (dateA == null && dateB == null) return 0;
          if (dateA == null) return -1;
          if (dateB == null) return 1;
          return DateTime.parse(dateA).compareTo(DateTime.parse(dateB));
        });
        double eventTotal;
        final rawTotal = eventCostMap[eventId] ??
            (payments.first['total_amount'] ?? payments.first['amount'] ?? 0);
        eventTotal = rawTotal is num
            ? rawTotal.toDouble()
            : double.tryParse(rawTotal.toString()) ?? 0;
        double runningTotal = eventTotal;
        for (final payment in payments) {
          var paidRaw = (payment['credit_amount'] ?? payment['amount'] ?? 0);
          double paid = (paidRaw is int)
              ? paidRaw.toDouble()
              : (paidRaw is double
                  ? paidRaw
                  : double.tryParse(paidRaw.toString()) ?? 0);
          paymentHistory.add({
            'date': payment['date'],
            'book_no': payment['book_no'],
            'leaf_no': payment['leaf_no'],
            'event_name': payment['event_name'],
            'total_amount': runningTotal, // total before this payment
            'credit_amount': paid,
            'balance': runningTotal - paid, // remaining after this payment
            'is_conversion': false, // Regular payment, not a conversion
          });
          runningTotal -= paid;
          if (runningTotal < 0) {
            runningTotal = 0;
          }
        }
      }

      setState(() {
        _eventTransactions = paymentHistory;
        _filteredTransactions = _eventTransactions;
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error loading family event data: $e',
            name: 'MemberProfileScreen');
      }
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _applyDateFilter() {
    setState(() {
      _filteredTransactions = _eventTransactions.where((transaction) {
        if (transaction['date'] == null) {
          return false; // Exclude transactions with no date when filtering
        }

        final transactionDate = DateTime.parse(transaction['date']);

        // Check if date is within the selected range
        bool isAfterStart =
            _startDate == null || !transactionDate.isBefore(_startDate!);

        bool isBeforeEnd = _endDate == null ||
            !transactionDate.isAfter(
                _endDate!.add(const Duration(days: 1))); // Include end date

        return isAfterStart && isBeforeEnd;
      }).toList();
    });
  }

  void _clearFilters() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _filteredTransactions = _eventTransactions;
    });
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isStartDate
          ? _startDate ?? DateTime.now()
          : _endDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _startDate = picked;
          // Ensure end date is not before start date
          if (_endDate != null && _endDate!.isBefore(_startDate!)) {
            _endDate = _startDate;
          }
        } else {
          _endDate = picked;
          // Ensure start date is not after end date
          if (_startDate != null && _startDate!.isAfter(_endDate!)) {
            _startDate = _endDate;
          }
        }
      });
      _applyDateFilter();
    }
  }

  Future<void> _printMemberProfile() async {
    if (_filteredTransactions.isEmpty) {
      final scaffoldMessenger = ScaffoldMessenger.of(context);
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text(_translate('noTransactionsToPrint')),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isPrinting = true);

    try {
      final filePath = await generateMemberProfileHtml(
        familyId: _currentFamily.familyId,
        headName: _currentFamily.headName,
        address: _currentFamily.address ?? '',
        receipts: _filteredTransactions,
        unit: _currentFamily.unit ?? '',
      );

      await openHtmlInBrowser(filePath);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_translate('profileOpened')),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error printing member profile: $e',
            name: 'MemberProfileScreen');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_translate('errorPrinting')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPrinting = false);
      }
    }
  }

  // Method to refresh family data to get latest reg_debt
  Future<void> _refreshFamilyData() async {
    try {
      final refreshedFamily =
          await _databaseService.getFamily(widget.family.familyId);
      if (refreshedFamily != null) {
        setState(() {
          _currentFamily = refreshedFamily;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error refreshing family data: $e',
            name: 'MemberProfileScreen');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.indigo.shade800;
    final secondaryColor = Colors.deepPurple.shade600;
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _translate('memberProfile'),
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Language toggle button
          _keyboardHelper.buildFocusedButton(
            index: 1,
            child: IconButton(
              icon: Text(
                languageProvider.isEnglish ? 'ML' : 'EN',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              onPressed: () {
                languageProvider.toggleLanguage();
              },
              tooltip: languageProvider.isEnglish
                  ? 'Switch to Malayalam'
                  : 'Switch to English',
            ),
          ),
          IconButton(
            icon:
                Icon(_showFilters ? Icons.filter_list_off : Icons.filter_list),
            tooltip: _showFilters ? 'Hide Filters' : 'Show Filters',
            onPressed: () {
              setState(() {
                _showFilters = !_showFilters;
              });
            },
          ),
          _keyboardHelper.buildFocusedButton(
            index: 0,
            child: IconButton(
              icon: const Icon(Icons.print),
              tooltip: _translate('printProfile'),
              onPressed: _isPrinting ? null : _printMemberProfile,
            ),
          ),
        ],
      ),
      body: _keyboardHelper.wrapWithKeyboardListener(
        onButtonActivated: _onButtonActivated,
        onTextFieldActivated: _onTextFieldActivated,
        onEscape: _onEscape,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Family header info
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          primaryColor,
                          secondaryColor,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _currentFamily.headName,
                                style: GoogleFonts.poppins(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Text(
                                '${_translate('id')}: ${_currentFamily.familyId}',
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (_currentFamily.address != null &&
                            _currentFamily.address!.isNotEmpty)
                          Text(
                            _currentFamily.address!,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        const SizedBox(height: 5),
                        if (_currentFamily.unit != null &&
                            _currentFamily.unit!.isNotEmpty)
                          Text(
                            '${_translate('unit')}: ${_currentFamily.unit!}',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        if (_currentFamily.contact != null &&
                            _currentFamily.contact!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Text(
                              '${_translate('contact')}: ${_currentFamily.contact}',
                              style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Date Filter UI
                  if (_showFilters)
                    Container(
                      padding: const EdgeInsets.all(16),
                      color: Colors.grey.shade100,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _translate('filterByDate'),
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () => _selectDate(context, true),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: Colors.grey.shade300),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _startDate != null
                                              ? DateFormat('dd/MM/yyyy')
                                                  .format(_startDate!)
                                              : _translate('startDate'),
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: _startDate != null
                                                ? Colors.black
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                        const Icon(Icons.calendar_today,
                                            size: 18),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: InkWell(
                                  onTap: () => _selectDate(context, false),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: Colors.grey.shade300),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _endDate != null
                                              ? DateFormat('dd/MM/yyyy')
                                                  .format(_endDate!)
                                              : _translate('endDate'),
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: _endDate != null
                                                ? Colors.black
                                                : Colors.grey.shade600,
                                          ),
                                        ),
                                        const Icon(Icons.calendar_today,
                                            size: 18),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              TextButton.icon(
                                onPressed: _clearFilters,
                                icon: const Icon(Icons.clear, size: 18),
                                label: Text(
                                  _translate('clearFilters'),
                                  style: GoogleFonts.poppins(fontSize: 14),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red.shade700,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  // Section title
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _translate('transactions'),
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        Text(
                          '${_filteredTransactions.length} ${_translate('records')}',
                          style: GoogleFonts.poppins(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Transactions list headers
                  Container(
                    color: Colors.grey[100],
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        SizedBox(
                            width: 30,
                            child: Text('#',
                                style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold))),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 3,
                          child: Text(_translate('date'),
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(_translate('receipt'),
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold)),
                        ),
                        Expanded(
                          flex: 3,
                          child: Text(_translate('event'),
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(_translate('total'),
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold, fontSize: 13),
                              textAlign: TextAlign.end),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(_translate('credit'),
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold, fontSize: 13),
                              textAlign: TextAlign.end),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(_translate('balance'),
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold, fontSize: 13),
                              textAlign: TextAlign.end),
                        ),
                      ],
                    ),
                  ),

                  // Transactions list
                  Expanded(
                    child: _filteredTransactions.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 48,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _translate('noTransactions'),
                                  style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                if (_startDate != null || _endDate != null)
                                  TextButton.icon(
                                    onPressed: _clearFilters,
                                    icon: const Icon(Icons.refresh),
                                    label: Text(
                                      _translate('clearFilters'),
                                      style: GoogleFonts.poppins(),
                                    ),
                                  ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _filteredTransactions.length,
                            itemBuilder: (context, index) {
                              final transaction = _filteredTransactions[index];
                              return Container(
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Colors.grey[300]!,
                                      width: 1,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 12),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 30,
                                      child: Text(
                                        '${index + 1}',
                                        style:
                                            GoogleFonts.poppins(fontSize: 13),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        transaction['date'] != null
                                            ? DateFormat('dd/MM/yyyy').format(
                                                DateTime.parse(
                                                    transaction['date']))
                                            : 'N/A',
                                        style:
                                            GoogleFonts.poppins(fontSize: 13),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        '${transaction['book_no'] ?? ''}/${transaction['leaf_no'] ?? ''}',
                                        style:
                                            GoogleFonts.poppins(fontSize: 13),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        transaction['event_name'] ?? 'Unknown',
                                        style:
                                            GoogleFonts.poppins(fontSize: 13),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        currencyFormat.format(
                                            transaction['total_amount'] ?? 0),
                                        style:
                                            GoogleFonts.poppins(fontSize: 13),
                                        textAlign: TextAlign.end,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        currencyFormat.format(
                                            transaction['credit_amount'] ?? 0),
                                        style: GoogleFonts.poppins(
                                          fontSize: 13,
                                          color: Colors.green[700],
                                        ),
                                        textAlign: TextAlign.end,
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        // Show blank for conversion rows, otherwise show balance
                                        (transaction['is_conversion'] == true)
                                            ? ''
                                            : currencyFormat.format(
                                                transaction['balance'] ?? 0),
                                        style: GoogleFonts.poppins(
                                          fontSize: 13,
                                          color:
                                              (transaction['balance'] ?? 0) > 0
                                                  ? Colors.red[700]
                                                  : Colors.black,
                                        ),
                                        textAlign: TextAlign.end,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
