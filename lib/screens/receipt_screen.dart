import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/log_service.dart';
import 'dart:developer' as developer;
import 'dart:async';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import 'package:flutter/foundation.dart';

class ReceiptScreen extends StatefulWidget {
  const ReceiptScreen({super.key});

  @override
  State<ReceiptScreen> createState() => _ReceiptScreenState();
}

class _ReceiptScreenState extends State<ReceiptScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime? _startDate;
  DateTime? _endDate;

  // Translations map made static const for better performance
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'receiptManagement': 'Receipt Management',
      'commonReceipt': 'Common Receipt',
      'memberReceipt': 'Member Receipt',
      'receiptHistory': 'Receipt History',
      'fromDate': 'From Date',
      'toDate': 'To Date',
      'goToDashboard': 'Go to Dashboard',
      'clearFilter': 'Clear filter',
      'noReceiptsFound': 'No receipts found',
      'today': 'Today',
      'yesterday': 'Yesterday',
      'receiptDetails': 'Receipt Details',
      'familyId': 'Family ID',
      'payer': 'Payer',
      'event': 'Event',
      'amount': 'Amount',
      'date': 'Date',
      'bookNo': 'Book No',
      'leafNo': 'Leaf No',
      'paymentMode': 'Payment Mode',
      'close': 'Close',
      'familyIdHeadName': 'Family ID / Head Name',
      'payerName': 'Payer Name',
      'eventName': 'Event Name',
      'voucherNo': 'Voucher No',
      'name': 'Name',
      'description': 'Description',
      'saveReceipt': 'Save Receipt',
      'commonReceiptDetails': 'Common Receipt Details',
      'paymentReceipt': 'Payment Receipt',
      'searchFamilies': 'Type to search families or select "Other"',
      'searchFamiliesHint': 'Type to search families',
      'selectFamily': 'Please select a family',
      'selectEvent': 'Select Event',
      'enterAmount': 'Please enter amount',
      'enterBookNumber': 'Please enter book number',
      'enterLeafNumber': 'Please enter leaf number',
      'invalidNumber': 'Please enter a valid number',
      'amountGreaterThanZero': 'Amount must be greater than zero',
      'selectEventsTo': 'Select Events to Pay:',
      'totalAmountToPay': 'Total Amount to Pay:',
      'payAdditionalDebt': 'Pay Additional Debt:',
      'includeAdditionalDebt': 'Include Additional Debt',
      'registrationDebt': 'Registration Debt:',
      'payment': 'Payment:',
      'remainingDebt': 'Remaining Debt:',
      'enterPaymentAmount': 'Enter amount',
      'mustBeGreaterThanZero': 'Must be > 0',
      'exceedsRemaining': 'Exceeds remaining',
      'exceedsDebt': 'Exceeds debt',
      'invalidNumberShort': 'Invalid number'
    },
    'ml': {
      'receiptManagement': 'രസീത് മാനേജ്മെന്റ്',
      'commonReceipt': 'പൊതു രസീത്',
      'memberReceipt': 'അംഗ രസീത്',
      'receiptHistory': 'രസീത് ചരിത്രം',
      'fromDate': 'തീയതി മുതൽ',
      'toDate': 'തീയതി വരെ',
      'goToDashboard': 'ഡാഷ്ബോർഡിലേക്ക് പോകുക',
      'clearFilter': 'ഫിൽട്ടർ മായ്ക്കുക',
      'noReceiptsFound': 'രസീതുകളൊന്നും കണ്ടെത്തിയില്ല',
      'today': 'ഇന്ന്',
      'yesterday': 'ഇന്നലെ',
      'receiptDetails': 'രസീത് വിശദാംശങ്ങൾ',
      'familyId': 'കുടുംബ ഐഡി',
      'payer': 'പണമടയ്ക്കുന്നയാൾ',
      'event': 'ഇവന്റ്',
      'amount': 'തുക',
      'date': 'തീയതി',
      'bookNo': 'ബുക്ക് നമ്പർ',
      'leafNo': 'ലീഫ് നമ്പർ',
      'paymentMode': 'പേയ്മെന്റ് മോഡ്',
      'close': 'അടയ്ക്കുക',
      'familyIdHeadName': 'കുടുംബ ഐഡി /ഗൃഹനാഥന്‍',
      'payerName': 'പണമടയ്ക്കുന്നയാളുടെ പേര്',
      'eventName': 'ഇവന്റിന്റെ പേര്',
      'voucherNo': 'വൗച്ചർ നമ്പർ',
      'name': 'പേര്',
      'description': 'വിവരണം',
      'saveReceipt': 'രസീത് സേവ് ചെയ്യുക',
      'commonReceiptDetails': 'പൊതു രസീത് വിശദാംശങ്ങൾ',
      'paymentReceipt': 'പേയ്മെന്റ് രസീത്',
      'searchFamilies':
          'കുടുംബങ്ങൾ തിരയാൻ ടൈപ്പ് ചെയ്യുക അല്ലെങ്കിൽ "മറ്റുള്ളവ" തിരഞ്ഞെടുക്കുക',
      'searchFamiliesHint': 'കുടുംബങ്ങൾ തിരയാൻ ടൈപ്പ് ചെയ്യുക',
      'selectFamily': 'ദയവായി ഒരു കുടുംബം തിരഞ്ഞെടുക്കുക',
      'selectEvent': 'ഇവന്റ് തിരഞ്ഞെടുക്കുക',
      'enterAmount': 'ദയവായി തുക നൽകുക',
      'enterBookNumber': 'ദയവായി ബുക്ക് നമ്പർ നൽകുക',
      'enterLeafNumber': 'ദയവായി ലീഫ് നമ്പർ നൽകുക',
      'invalidNumber': 'ദയവായി സാധുവായ നമ്പർ നൽകുക',
      'amountGreaterThanZero': 'തുക പൂജ്യത്തേക്കാൾ കൂടുതലായിരിക്കണം',
      'selectEventsTo': 'പണമടയ്ക്കാനുള്ള ഇവന്റുകൾ തിരഞ്ഞെടുക്കുക:',
      'totalAmountToPay': 'മൊത്തം പണമടയ്ക്കേണ്ട തുക:',
      'payAdditionalDebt': 'അധിക കടം അടയ്ക്കുക:',
      'includeAdditionalDebt': 'അധിക കടം ഉൾപ്പെടുത്തുക',
      'registrationDebt': 'രജിസ്ട്രേഷൻ കടം:',
      'payment': 'പേയ്മെന്റ്:',
      'remainingDebt': 'ബാക്കിയുള്ള കടം:',
      'enterPaymentAmount': 'തുക നൽകുക',
      'mustBeGreaterThanZero': '0 നേക്കാൾ കൂടുതലായിരിക്കണം',
      'exceedsRemaining': 'ബാക്കിയുള്ളത് കവിയുന്നു',
      'exceedsDebt': 'കടം കവിയുന്നു',
      'invalidNumberShort': 'അസാധുവായ നമ്പർ'
    }
  };

  // Helper function to get translations
  String _translate(String key) {
    return _translations[
            context.read<LanguageProvider>().isEnglish ? 'en' : 'ml']?[key] ??
        key;
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Set default dates
    _startDate = DateTime.now().subtract(const Duration(days: 30));
    _endDate = DateTime.now();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_translate('receiptManagement')),
        backgroundColor: const Color.fromARGB(255, 40, 53, 147),
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          // Refresh button
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () {
              setState(() {
                // Reset dates to default
                _startDate = DateTime.now().subtract(const Duration(days: 30));
                _endDate = DateTime.now();
              });
            },
          ),
          // Language toggle button
          IconButton(
            icon: Text(
              context.watch<LanguageProvider>().isEnglish ? 'ML' : 'EN',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              context.read<LanguageProvider>().toggleLanguage();
            },
            tooltip: context.watch<LanguageProvider>().isEnglish
                ? 'Switch to Malayalam'
                : 'Switch to English',
          ),
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: _translate('goToDashboard'),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: const Color.fromARGB(255, 226, 226, 226),
          labelColor: const Color.fromARGB(255, 226, 226, 226),
          unselectedLabelColor: Colors.grey,
          tabs: [
            Tab(
              icon: const Icon(Icons.receipt),
              text: _translate('commonReceipt'),
            ),
            Tab(
              icon: const Icon(Icons.person),
              text: _translate('memberReceipt'),
            ),
          ],
        ),
      ),
      body: Row(
        children: [
          // Left side - Receipt Forms
          Expanded(
            flex: 3,
            child: TabBarView(
              controller: _tabController,
              children: [
                Consumer<LanguageProvider>(
                  builder: (context, languageProvider, child) {
                    return CommonReceiptForm();
                  },
                ),
                Consumer<LanguageProvider>(
                  builder: (context, languageProvider, child) {
                    return MemberReceiptForm();
                  },
                ),
              ],
            ),
          ),
          // Right side - History Panel
          Container(
            width: 400,
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: Colors.grey.shade300,
                  width: 1,
                ),
              ),
            ),
            child: Column(
              children: [
                // History Header
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _translate('receiptHistory'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: _startDate ?? DateTime.now(),
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime.now(),
                                  builder: (context, child) {
                                    return Theme(
                                      data: Theme.of(context).copyWith(
                                        colorScheme: const ColorScheme.light(
                                          primary: Colors.teal,
                                          onPrimary: Colors.white,
                                          onSurface: Colors.black,
                                        ),
                                      ),
                                      child: child!,
                                    );
                                  },
                                );
                                if (date != null) {
                                  setState(() {
                                    _startDate = date;
                                  });
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.calendar_today,
                                        size: 16, color: Colors.teal.shade700),
                                    const SizedBox(width: 8),
                                    Text(
                                      _startDate == null
                                          ? _translate('fromDate')
                                          : DateFormat('dd/MM/yyyy')
                                              .format(_startDate!),
                                      style: TextStyle(
                                        color: _startDate == null
                                            ? Colors.grey.shade600
                                            : Colors.grey.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: InkWell(
                              onTap: () async {
                                final date = await showDatePicker(
                                  context: context,
                                  initialDate: _endDate ?? DateTime.now(),
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime.now(),
                                  builder: (context, child) {
                                    return Theme(
                                      data: Theme.of(context).copyWith(
                                        colorScheme: const ColorScheme.light(
                                          primary: Colors.teal,
                                          onPrimary: Colors.white,
                                          onSurface: Colors.black,
                                        ),
                                      ),
                                      child: child!,
                                    );
                                  },
                                );
                                if (date != null) {
                                  setState(() {
                                    _endDate = date;
                                  });
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  border:
                                      Border.all(color: Colors.grey.shade300),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.calendar_today,
                                        size: 16, color: Colors.teal.shade700),
                                    const SizedBox(width: 8),
                                    Text(
                                      _endDate == null
                                          ? _translate('toDate')
                                          : DateFormat('dd/MM/yyyy')
                                              .format(_endDate!),
                                      style: TextStyle(
                                        color: _endDate == null
                                            ? Colors.grey.shade600
                                            : Colors.grey.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (_startDate != null || _endDate != null)
                            IconButton(
                              icon: const Icon(Icons.clear, size: 20),
                              onPressed: () {
                                setState(() {
                                  _startDate = null;
                                  _endDate = null;
                                });
                              },
                              tooltip: _translate('clearFilter'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                // History Content
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      ReceiptHistoryPanel(
                        receiptType: 'common',
                        startDate: _startDate,
                        endDate: _endDate,
                        isEnglish: context.watch<LanguageProvider>().isEnglish,
                        translations: _translations,
                      ),
                      ReceiptHistoryPanel(
                        receiptType: 'member',
                        startDate: _startDate,
                        endDate: _endDate,
                        isEnglish: context.watch<LanguageProvider>().isEnglish,
                        translations: _translations,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ReceiptHistoryPanel extends StatefulWidget {
  final String receiptType;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isEnglish;
  final Map<String, Map<String, String>> translations;

  const ReceiptHistoryPanel({
    super.key,
    required this.receiptType,
    this.startDate,
    this.endDate,
    required this.isEnglish,
    required this.translations,
  });

  @override
  State<ReceiptHistoryPanel> createState() => _ReceiptHistoryPanelState();
}

class _ReceiptHistoryPanelState extends State<ReceiptHistoryPanel> {
  final DatabaseService _databaseService = DatabaseService();
  final LogService _logService = LogService();
  bool _isLoading = false;
  List<Map<String, dynamic>> _receipts = [];
  Map<String, List<Map<String, dynamic>>> _groupedReceipts = {};

  // Filter controllers for book number and leaf number
  final TextEditingController _bookNoController = TextEditingController();
  final TextEditingController _leafNoController = TextEditingController();

  String _translate(String key) {
    return widget.translations[widget.isEnglish ? 'en' : 'ml']?[key] ?? key;
  }

  @override
  void initState() {
    super.initState();
    _loadReceipts();
  }

  @override
  void dispose() {
    _bookNoController.dispose();
    _leafNoController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ReceiptHistoryPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startDate != widget.startDate ||
        oldWidget.endDate != widget.endDate) {
      _loadReceipts();
    }
  }

  Future<void> _loadReceipts() async {
    setState(() => _isLoading = true);
    try {
      final db = await _databaseService.database;
      String tableName =
          widget.receiptType == 'common' ? 'common_receipt' : 'member_receipts';

      String query = 'SELECT * FROM $tableName';
      List<dynamic> whereArgs = [];
      List<String> whereConditions = [];

      // Exclude SBI and Co-operative receipts from receipt history
      whereConditions.add('''(
        event_name IS NULL OR (
          event_name NOT LIKE '%sbi%' AND 
          event_name NOT LIKE '%SBI%' AND
          event_name NOT LIKE '%co-operative%' AND
          event_name NOT LIKE '%Co-operative%' AND
          event_name NOT LIKE '%CO-OPERATIVE%' AND
          event_name NOT LIKE '%cooperative%' AND
          event_name NOT LIKE '%Cooperative%' AND
          event_name NOT LIKE '%COOPERATIVE%'
        )
      )''');

      if (widget.startDate != null) {
        whereConditions.add('date >= ?');
        whereArgs.add(widget.startDate!.toIso8601String());
      }

      if (widget.endDate != null) {
        whereConditions.add('date <= ?');
        whereArgs.add(widget.endDate!.toIso8601String());
      }

      // Add book number filter
      if (_bookNoController.text.isNotEmpty) {
        whereConditions.add('book_no LIKE ?');
        whereArgs.add('%${_bookNoController.text}%');
      }

      // Add leaf number filter
      if (_leafNoController.text.isNotEmpty) {
        whereConditions.add('leaf_no LIKE ?');
        whereArgs.add('%${_leafNoController.text}%');
      }

      if (whereConditions.isNotEmpty) {
        query += ' WHERE ' + whereConditions.join(' AND ');
      }

      query += ' ORDER BY date DESC';

      final List<Map<String, dynamic>> results =
          await db.rawQuery(query, whereArgs);

      // Group receipts by date
      final Map<String, List<Map<String, dynamic>>> grouped = {};
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));

      for (var receipt in results) {
        final date = DateTime.parse(receipt['date']);
        String groupKey;

        if (date.year == today.year &&
            date.month == today.month &&
            date.day == today.day) {
          groupKey = 'Today';
        } else if (date.year == yesterday.year &&
            date.month == yesterday.month &&
            date.day == yesterday.day) {
          groupKey = 'Yesterday';
        } else {
          groupKey = DateFormat('dd/MM/yyyy').format(date);
        }

        if (!grouped.containsKey(groupKey)) {
          grouped[groupKey] = [];
        }
        grouped[groupKey]!.add(receipt);
      }

      setState(() {
        _receipts = results;
        _groupedReceipts = grouped;
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error loading receipts: $e', name: 'ReceiptScreen');
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        // Book No and Leaf No filters
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _bookNoController,
                  decoration: InputDecoration(
                    labelText: 'Book No',
                    prefixIcon:
                        Icon(Icons.book, size: 16, color: Colors.teal.shade700),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    // Trigger reload when filter changes
                    _loadReceipts();
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  controller: _leafNoController,
                  decoration: InputDecoration(
                    labelText: 'Leaf No',
                    prefixIcon: Icon(Icons.receipt_long,
                        size: 16, color: Colors.teal.shade700),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    isDense: true,
                  ),
                  onChanged: (value) {
                    // Trigger reload when filter changes
                    _loadReceipts();
                  },
                ),
              ),
              if (_bookNoController.text.isNotEmpty ||
                  _leafNoController.text.isNotEmpty)
                IconButton(
                  icon: const Icon(Icons.clear, size: 20),
                  onPressed: () {
                    setState(() {
                      _bookNoController.clear();
                      _leafNoController.clear();
                    });
                    _loadReceipts();
                  },
                  tooltip: 'Clear book/leaf filters',
                ),
            ],
          ),
        ),
        // Content area
        Expanded(
          child: _receipts.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.receipt_long,
                        size: 48,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _translate('noReceiptsFound'),
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _groupedReceipts.length,
                  itemBuilder: (context, index) {
                    final date = _groupedReceipts.keys.elementAt(index);
                    final receipts = _groupedReceipts[date]!;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8.0),
                          child: Text(
                            date == 'Today'
                                ? _translate('today')
                                : date == 'Yesterday'
                                    ? _translate('yesterday')
                                    : date,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ),
                        ...receipts.map((receipt) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      widget.receiptType == 'common'
                                          ? Colors.teal.shade100
                                          : Colors.purple.shade100,
                                  child: Icon(
                                    widget.receiptType == 'common'
                                        ? Icons.receipt
                                        : Icons.person,
                                    color: widget.receiptType == 'common'
                                        ? Colors.teal
                                        : Colors.purple,
                                  ),
                                ),
                                title: Text(
                                  widget.receiptType == 'common'
                                      ? receipt['payer_name']
                                      : '${receipt['family_id']} - ${receipt['member_name']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(
                                  widget.receiptType == 'common'
                                      ? receipt['event_name']
                                      : receipt['event_name'],
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '₹${receipt['amount'].toStringAsFixed(2)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.green.shade700,
                                      ),
                                    ),
                                    Text(
                                      'Book: ${receipt['book_no']} | Leaf: ${receipt['leaf_no']}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  // Show receipt details
                                  showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: Text(
                                        _translate('receiptDetails'),
                                        style: TextStyle(
                                          color: widget.receiptType == 'common'
                                              ? Colors.teal.shade700
                                              : Colors.purple.shade700,
                                        ),
                                      ),
                                      content: SingleChildScrollView(
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            _buildDetailRow(
                                                '${_translate('familyId')}:',
                                                receipt['family_id'] ?? 'N/A'),
                                            _buildDetailRow(
                                              '${_translate('payer')}:',
                                              widget.receiptType == 'common'
                                                  ? receipt['payer_name']
                                                  : receipt['member_name'],
                                            ),
                                            _buildDetailRow(
                                                '${_translate('event')}:',
                                                receipt['event_name'] ?? 'N/A'),
                                            _buildDetailRow(
                                              '${_translate('amount')}:',
                                              '₹${(receipt['amount'] ?? 0).toStringAsFixed(2)}',
                                            ),
                                            _buildDetailRow(
                                              '${_translate('date')}:',
                                              DateFormat('dd/MM/yyyy').format(
                                                DateTime.parse(
                                                    receipt['date'] ??
                                                        DateTime.now()
                                                            .toIso8601String()),
                                              ),
                                            ),
                                            _buildDetailRow(
                                                '${_translate('bookNo')}:',
                                                receipt['book_no'] ?? 'N/A'),
                                            _buildDetailRow(
                                                '${_translate('leafNo')}:',
                                                receipt['leaf_no'] ?? 'N/A'),
                                            _buildDetailRow(
                                                '${_translate('paymentMode')}:',
                                                receipt['payment_mode'] ??
                                                    'Cash'),
                                          ],
                                        ),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          child: Text(_translate('close')),
                                        ),
                                        TextButton.icon(
                                          onPressed: () {
                                            Navigator.pop(context);
                                            _showEditReceiptDialog(receipt);
                                          },
                                          icon: const Icon(Icons.edit,
                                              color: Colors.blue),
                                          label: const Text('Edit',
                                              style: TextStyle(
                                                  color: Colors.blue)),
                                        ),
                                        TextButton.icon(
                                          onPressed: () {
                                            Navigator.pop(context);
                                            _showDeleteConfirmationDialog(
                                                receipt);
                                          },
                                          icon: const Icon(Icons.delete,
                                              color: Colors.red),
                                          label: const Text('Delete',
                                              style:
                                                  TextStyle(color: Colors.red)),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            )),
                      ],
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  // Delete confirmation dialog
  void _showDeleteConfirmationDialog(Map<String, dynamic> receipt) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red.shade700),
            const SizedBox(width: 8),
            const Text('Delete Receipt'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Are you sure you want to delete this receipt?'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      'Payer: ${widget.receiptType == 'common' ? receipt['payer_name'] : receipt['member_name']}'),
                  Text('Event: ${receipt['event_name'] ?? 'N/A'}'),
                  Text(
                      'Amount: ₹${(receipt['amount'] ?? 0).toStringAsFixed(2)}'),
                  Text(
                      'Book: ${receipt['book_no']} | Leaf: ${receipt['leaf_no']}'),
                  Text('Receipt ID: ${receipt['receipt_id']}'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'This action cannot be undone.',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteReceipt(receipt);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  // Delete receipt from database
  Future<void> _deleteReceipt(Map<String, dynamic> receipt) async {
    try {
      final db = await _databaseService.database;
      final tableName =
          widget.receiptType == 'common' ? 'common_receipt' : 'member_receipts';

      // Log the deletion
      final payerName = widget.receiptType == 'common'
          ? receipt['payer_name']
          : receipt['member_name'];
      final eventName = receipt['event_name'] ?? 'N/A';
      final bookNo = receipt['book_no'] ?? 'N/A';
      final leafNo = receipt['leaf_no'] ?? 'N/A';
      final amount = (receipt['amount'] ?? 0).toStringAsFixed(2);

      await _logService.log(
        'RECEIPT DELETED - Type: ${widget.receiptType}, Payer: $payerName, Event: $eventName, Book/Leaf: $bookNo/$leafNo, Amount: ₹$amount',
        name: 'Receipt Management',
      );

      // For member receipts, we need complex business logic
      if (widget.receiptType == 'member') {
        await _deleteMemberReceiptWithBusinessLogic(receipt);
        return;
      }

      // For common receipts, simple delete
      await db.delete(
        tableName,
        where: 'receipt_id = ?',
        whereArgs: [receipt['receipt_id']],
      );

      // Reload receipts
      _loadReceipts();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Receipt deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error deleting receipt: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Complex business logic for deleting member receipts
  Future<void> _deleteMemberReceiptWithBusinessLogic(
    Map<String, dynamic> receipt,
  ) async {
    final db = await _databaseService.database;

    try {
      // Log the deletion before proceeding
      final payerName = receipt['member_name'] ?? 'N/A';
      final eventName = receipt['event_name'] ?? 'N/A';
      final bookNo = receipt['book_no'] ?? 'N/A';
      final leafNo = receipt['leaf_no'] ?? 'N/A';
      final amount = (receipt['amount'] ?? 0).toStringAsFixed(2);

      await _logService.log(
        'MEMBER RECEIPT DELETED - Payer: $payerName, Event: $eventName, Book/Leaf: $bookNo/$leafNo, Amount: ₹$amount, Family ID: ${receipt['family_id']}',
        name: 'Receipt Management',
      );

      await db.transaction((txn) async {
        final familyId = receipt['family_id'];
        final eventId = receipt['event_id'];
        final receiptAmount = receipt['amount'];

        // Get current event assignment details
        final eventAssignments = await txn.query(
          'event_assignment',
          where: 'family_id = ? AND event_id = ?',
          whereArgs: [familyId, eventId],
        );

        if (eventAssignments.isEmpty) {
          throw Exception('Event assignment not found');
        }

        final assignment = eventAssignments.first;
        final currentRemaining = assignment['remaining'] as double;
        final isConverted = (assignment['is_converted'] as int?) ?? 0;

        // Store initial remaining for converted events
        final initialRemaining = currentRemaining;

        // Add back the receipt amount to remaining
        final newRemaining = currentRemaining + receiptAmount;

        // Update event assignment - set is_paid to 0 since we're adding back amount
        await txn.update(
          'event_assignment',
          {
            'remaining': newRemaining,
            'is_paid': 0,
          },
          where: 'family_id = ? AND event_id = ?',
          whereArgs: [familyId, eventId],
        );

        // Add back the amount to family debt
        await txn.rawUpdate(
          'UPDATE family SET debt = debt + ? WHERE family_id = ?',
          [receiptAmount, familyId],
        );

        // Handle converted events
        if (isConverted == 1) {
          await txn.rawUpdate(
            'UPDATE family SET initial_debt = initial_debt - ? + ? WHERE family_id = ?',
            [initialRemaining, newRemaining, familyId],
          );

          // Also update the Previous Debt event assignment (event_id = 0)
          // Get current previous debt details to check initial state
          final prevDebtResult = await txn.query(
            'event_assignment',
            columns: ['remaining', 'is_paid'],
            where: 'family_id = ? AND event_id = 0',
            whereArgs: [familyId],
          );

          if (prevDebtResult.isNotEmpty) {
            final currentRemaining =
                prevDebtResult.first['remaining'] as double;

            // Update the previous debt remaining as per user specification
            await txn.rawUpdate(
              'UPDATE event_assignment SET remaining = remaining - ? + ? WHERE family_id = ? AND event_id = 0',
              [initialRemaining, newRemaining, familyId],
            );

            // Calculate what the new remaining will be
            final newPrevDebtRemaining =
                currentRemaining - initialRemaining + newRemaining;

            // Set is_paid = 0 if previous debt was zero initially and now becomes greater than zero
            if (currentRemaining <= 0 && newPrevDebtRemaining > 0) {
              await txn.rawUpdate(
                'UPDATE event_assignment SET is_paid = 0 WHERE family_id = ? AND event_id = 0',
                [familyId],
              );
            }
            // Set is_paid = 1 if remaining becomes zero or negative
            else if (newPrevDebtRemaining <= 0) {
              await txn.rawUpdate(
                'UPDATE event_assignment SET is_paid = 1 WHERE family_id = ? AND event_id = 0',
                [familyId],
              );
            }
          }
        }

        // Delete the receipt
        await txn.delete(
          'member_receipts',
          where: 'receipt_id = ?',
          whereArgs: [receipt['receipt_id']],
        );
      });

      // Reload receipts
      _loadReceipts();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Member receipt deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Helper method to check if an event is converted
  Future<bool> _checkIfEventIsConverted(String familyId, int eventId) async {
    try {
      final db = await _databaseService.database;
      final result = await db.query(
        'event_assignment',
        columns: ['is_converted'],
        where: 'family_id = ? AND event_id = ?',
        whereArgs: [familyId, eventId],
      );

      if (result.isNotEmpty) {
        return (result.first['is_converted'] as int?) == 1;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Edit receipt dialog
  void _showEditReceiptDialog(Map<String, dynamic> receipt) {
    final formKey = GlobalKey<FormState>();

    // Controllers for edit form
    final payerNameController = TextEditingController(
        text: widget.receiptType == 'common'
            ? receipt['payer_name']
            : receipt['member_name']);
    final eventNameController =
        TextEditingController(text: receipt['event_name'] ?? '');
    final amountController =
        TextEditingController(text: (receipt['amount'] ?? 0).toString());
    final bookNoController =
        TextEditingController(text: receipt['book_no'] ?? '');
    final leafNoController =
        TextEditingController(text: receipt['leaf_no'] ?? '');
    final chequeNoController =
        TextEditingController(text: receipt['cheque_no'] ?? '');
    DateTime selectedDate =
        DateTime.parse(receipt['date'] ?? DateTime.now().toIso8601String());
    String selectedPaymentMode = receipt['payment_mode'] ?? 'Cash';

    // Check if this is a converted event (for member receipts only)
    bool isConvertedEvent = false;
    if (widget.receiptType == 'member' && receipt['event_id'] != null) {
      _checkIfEventIsConverted(receipt['family_id'], receipt['event_id'])
          .then((converted) {
        // We'll handle this in the form validation or disable certain fields
      });
    }

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.edit, color: Colors.blue.shade700),
              const SizedBox(width: 8),
              const Text('Edit Receipt'),
            ],
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Payer Name (read-only for member receipts)
                  TextFormField(
                    controller: payerNameController,
                    decoration: const InputDecoration(
                      labelText: 'Payer Name',
                      prefixIcon: Icon(Icons.person),
                    ),
                    enabled: widget.receiptType ==
                        'common', // Only editable for common receipts
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter payer name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Event Name
                  TextFormField(
                    controller: eventNameController,
                    decoration: const InputDecoration(
                      labelText: 'Event Name',
                      prefixIcon: Icon(Icons.event),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter event name';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Amount
                  TextFormField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount',
                      prefixIcon: Icon(Icons.currency_rupee),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter amount';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Please enter a valid number';
                      }
                      if (double.parse(value) <= 0) {
                        return 'Amount must be greater than zero';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Date
                  InkWell(
                    onTap: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null && picked != selectedDate) {
                        setDialogState(() {
                          selectedDate = picked;
                        });
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Date',
                        prefixIcon: Icon(Icons.calendar_today),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(DateFormat('dd/MM/yyyy').format(selectedDate)),
                          const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Book No
                  TextFormField(
                    controller: bookNoController,
                    decoration: const InputDecoration(
                      labelText: 'Book No',
                      prefixIcon: Icon(Icons.book),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter book number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Leaf No
                  TextFormField(
                    controller: leafNoController,
                    decoration: const InputDecoration(
                      labelText: 'Leaf No',
                      prefixIcon: Icon(Icons.receipt_long),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter leaf number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Cheque No (optional)
                  TextFormField(
                    controller: chequeNoController,
                    decoration: const InputDecoration(
                      labelText: 'Cheque No (Optional)',
                      prefixIcon: Icon(Icons.receipt),
                      hintText: 'Enter cheque number if applicable',
                    ),
                    // No validator since it's optional
                  ),
                  const SizedBox(height: 16),

                  // Payment Mode
                  DropdownButtonFormField<String>(
                    value: selectedPaymentMode,
                    decoration: const InputDecoration(
                      labelText: 'Payment Mode',
                      prefixIcon: Icon(Icons.payment),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                      DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedPaymentMode = value;
                        });
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(context);
                  _updateReceipt(
                    receipt,
                    payerNameController.text,
                    eventNameController.text,
                    double.parse(amountController.text),
                    selectedDate,
                    bookNoController.text,
                    leafNoController.text,
                    selectedPaymentMode,
                    chequeNoController.text,
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
              ),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  // Update receipt in database
  Future<void> _updateReceipt(
    Map<String, dynamic> originalReceipt,
    String payerName,
    String eventName,
    double amount,
    DateTime date,
    String bookNo,
    String leafNo,
    String paymentMode,
    String chequeNo,
  ) async {
    try {
      final db = await _databaseService.database;
      final tableName =
          widget.receiptType == 'common' ? 'common_receipt' : 'member_receipts';

      // Log the update with before and after details
      final originalPayerName = widget.receiptType == 'common'
          ? originalReceipt['payer_name']
          : originalReceipt['member_name'];
      final originalEventName = originalReceipt['event_name'] ?? 'N/A';
      final originalBookNo = originalReceipt['book_no'] ?? 'N/A';
      final originalLeafNo = originalReceipt['leaf_no'] ?? 'N/A';
      final originalAmount =
          (originalReceipt['amount'] ?? 0).toStringAsFixed(2);

      await _logService.log(
        'RECEIPT UPDATED - Type: ${widget.receiptType}\n'
        'BEFORE: Payer: $originalPayerName, Event: $originalEventName, Book/Leaf: $originalBookNo/$originalLeafNo, Amount: ₹$originalAmount\n'
        'AFTER: Payer: $payerName, Event: $eventName, Book/Leaf: $bookNo/$leafNo, Amount: ₹${amount.toStringAsFixed(2)}',
        name: 'Receipt Management',
      );

      // For member receipts, we need complex business logic
      if (widget.receiptType == 'member') {
        await _updateMemberReceiptWithBusinessLogic(
          originalReceipt,
          payerName,
          eventName,
          amount,
          date,
          bookNo,
          leafNo,
          paymentMode,
        );
        return;
      }

      // For common receipts, simple update
      Map<String, dynamic> updateData = {
        'payer_name': payerName,
        'event_name': eventName,
        'amount': amount,
        'date': date.toIso8601String(),
        'book_no': bookNo,
        'leaf_no': leafNo,
        'payment_mode': paymentMode,
        'cheque_no': chequeNo.isEmpty ? null : chequeNo,
      };

      await db.update(
        tableName,
        updateData,
        where: 'receipt_id = ?',
        whereArgs: [originalReceipt['receipt_id']],
      );

      // Reload receipts
      _loadReceipts();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Receipt updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating receipt: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Complex business logic for updating member receipts
  Future<void> _updateMemberReceiptWithBusinessLogic(
    Map<String, dynamic> originalReceipt,
    String payerName,
    String eventName,
    double newAmount,
    DateTime date,
    String bookNo,
    String leafNo,
    String paymentMode,
  ) async {
    final db = await _databaseService.database;

    try {
      // Log the update with before and after details for member receipts
      final originalPayerName = originalReceipt['member_name'] ?? 'N/A';
      final originalEventName = originalReceipt['event_name'] ?? 'N/A';
      final originalBookNo = originalReceipt['book_no'] ?? 'N/A';
      final originalLeafNo = originalReceipt['leaf_no'] ?? 'N/A';
      final originalAmount =
          (originalReceipt['amount'] ?? 0).toStringAsFixed(2);

      await _logService.log(
        'MEMBER RECEIPT UPDATED - Family ID: ${originalReceipt['family_id']}\n'
        'BEFORE: Payer: $originalPayerName, Event: $originalEventName, Book/Leaf: $originalBookNo/$originalLeafNo, Amount: ₹$originalAmount\n'
        'AFTER: Payer: $payerName, Event: $eventName, Book/Leaf: $bookNo/$leafNo, Amount: ₹${newAmount.toStringAsFixed(2)}',
        name: 'Receipt Management',
      );

      await db.transaction((txn) async {
        final familyId = originalReceipt['family_id'];
        final eventId = originalReceipt['event_id'];
        final originalAmount = originalReceipt['amount'];

        // Get current event assignment details
        final eventAssignments = await txn.query(
          'event_assignment',
          where: 'family_id = ? AND event_id = ?',
          whereArgs: [familyId, eventId],
        );

        if (eventAssignments.isEmpty) {
          throw Exception('Event assignment not found');
        }

        final assignment = eventAssignments.first;
        final currentRemaining = assignment['remaining'] as double;
        final currentIsPaid = assignment['is_paid'] as int;
        final isConverted = (assignment['is_converted'] as int?) ?? 0;

        // Store initial remaining for converted events
        final initialRemaining = currentRemaining;

        // Calculate new remaining after adding back original amount
        final remainingAfterAddback = currentRemaining + originalAmount;

        // Check if new amount exceeds available remaining
        if (newAmount > remainingAfterAddback) {
          throw Exception(
              'New amount (₹${newAmount.toStringAsFixed(2)}) exceeds remaining balance (₹${remainingAfterAddback.toStringAsFixed(2)})');
        }

        // Calculate final remaining after subtracting new amount
        final finalRemaining = remainingAfterAddback - newAmount;

        // Update event assignment
        final newIsPaid = finalRemaining <= 0 ? 1 : 0;
        await txn.update(
          'event_assignment',
          {
            'remaining': finalRemaining,
            'is_paid': newIsPaid,
          },
          where: 'family_id = ? AND event_id = ?',
          whereArgs: [familyId, eventId],
        );

        // Update family debt
        await txn.rawUpdate(
          'UPDATE family SET debt = debt + ? - ? WHERE family_id = ?',
          [originalAmount, newAmount, familyId],
        );

        // Handle converted events
        if (isConverted == 1) {
          final newRemainingForInitialDebt = finalRemaining;
          await txn.rawUpdate(
            'UPDATE family SET initial_debt = initial_debt - ? + ? WHERE family_id = ?',
            [initialRemaining, newRemainingForInitialDebt, familyId],
          );

          // Also update the Previous Debt event assignment (event_id = 0)
          // Get current previous debt details to check initial state
          final prevDebtResult = await txn.query(
            'event_assignment',
            columns: ['remaining', 'is_paid'],
            where: 'family_id = ? AND event_id = 0',
            whereArgs: [familyId],
          );

          if (prevDebtResult.isNotEmpty) {
            final currentRemaining =
                prevDebtResult.first['remaining'] as double;

            // Update the previous debt remaining as per user specification
            await txn.rawUpdate(
              'UPDATE event_assignment SET remaining = remaining - ? + ? WHERE family_id = ? AND event_id = 0',
              [initialRemaining, newRemainingForInitialDebt, familyId],
            );

            // Calculate what the new remaining will be
            final newPrevDebtRemaining = currentRemaining -
                initialRemaining +
                newRemainingForInitialDebt;

            // Set is_paid = 0 if previous debt was zero initially and now becomes greater than zero
            if (currentRemaining <= 0 && newPrevDebtRemaining > 0) {
              await txn.rawUpdate(
                'UPDATE event_assignment SET is_paid = 0 WHERE family_id = ? AND event_id = 0',
                [familyId],
              );
            }
            // Set is_paid = 1 if remaining becomes zero or negative
            else if (newPrevDebtRemaining <= 0) {
              await txn.rawUpdate(
                'UPDATE event_assignment SET is_paid = 1 WHERE family_id = ? AND event_id = 0',
                [familyId],
              );
            }
          }
        }

        // Update the receipt
        await txn.update(
          'member_receipts',
          {
            'member_name': payerName,
            'event_name': eventName,
            'amount': newAmount,
            'date': date.toIso8601String(),
            'book_no': bookNo,
            'leaf_no': leafNo,
            'payment_mode': paymentMode,
          },
          where: 'receipt_id = ?',
          whereArgs: [originalReceipt['receipt_id']],
        );
      });

      // Reload receipts
      _loadReceipts();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Member receipt updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

class CommonReceiptForm extends StatefulWidget {
  const CommonReceiptForm({super.key});

  @override
  State<CommonReceiptForm> createState() => _CommonReceiptFormState();
}

class _CommonReceiptFormState extends State<CommonReceiptForm> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _databaseService = DatabaseService();
  bool _isLoading = false;

  // Helper function to get translations
  String _translate(String key) {
    final translations = {
      'en': {
        'commonReceiptDetails': 'Common Receipt Details',
        'familyIdHeadName': 'Family ID / Head Name',
        'payerName': 'Payer Name',
        'eventName': 'Event Name',
        'amount': 'Amount',
        'date': 'Date',
        'bookNo': 'Book No',
        'leafNo': 'Leaf No',
        'paymentMode': 'Payment Mode',
        'saveReceipt': 'Save Receipt',
        'searchFamilies': 'Family ID / Head Name',
        'searchFamiliesHint': 'Type to search families or select "Other"',
        'selectEvent': 'Select Event',
        'enterAmount': 'Please enter amount',
        'enterBookNumber': 'Please enter book number',
        'enterLeafNumber': 'Please enter leaf number',
        'invalidNumber': 'Please enter a valid number',
        'amountGreaterThanZero': 'Amount must be greater than zero',
      },
      'ml': {
        'commonReceiptDetails': 'പൊതു രസീത് വിശദാംശങ്ങൾ',
        'familyIdHeadName': 'കുടുംബ ഐഡി / തലവന്റെ പേര്',
        'payerName': 'പണമടയ്ക്കുന്നയാളുടെ പേര്',
        'eventName': 'ഇവന്റിന്റെ പേര്',
        'amount': 'തുക',
        'date': 'തീയതി',
        'bookNo': 'ബുക്ക് നമ്പർ',
        'leafNo': 'ലീഫ് നമ്പർ',
        'paymentMode': 'പേയ്മെന്റ് മോഡ്',
        'saveReceipt': 'രസീത് സേവ് ചെയ്യുക',
        'searchFamilies': 'കുടുംബ ഐഡി / തലവന്റെ പേര്',
        'searchFamiliesHint':
            'കുടുംബങ്ങൾ തിരയാൻ ടൈപ്പ് ചെയ്യുക അല്ലെങ്കിൽ "മറ്റുള്ളവ" തിരഞ്ഞെടുക്കുക',
        'selectEvent': 'ഇവന്റ് തിരഞ്ഞെടുക്കുക',
        'enterAmount': 'ദയവായി തുക നൽകുക',
        'enterBookNumber': 'ദയവായി ബുക്ക് നമ്പർ നൽകുക',
        'enterLeafNumber': 'ദയവായി ലീഫ് നമ്പർ നൽകുക',
        'invalidNumber': 'ദയവായി സാധുവായ നമ്പർ നൽകുക',
        'amountGreaterThanZero': 'തുക പൂജ്യത്തേക്കാൾ കൂടുതലായിരിക്കണം',
      }
    };
    return translations[
            context.read<LanguageProvider>().isEnglish ? 'en' : 'ml']?[key] ??
        key;
  }

  // Form controllers
  final TextEditingController _familyIdController = TextEditingController();
  final TextEditingController _payerNameController = TextEditingController();
  final FocusNode _payerNameFocusNode = FocusNode();
  String? _selectedEventName;
  final TextEditingController _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _bookNoController = TextEditingController();
  final TextEditingController _leafNoController = TextEditingController();
  final TextEditingController _chequeNoController = TextEditingController();

  // Search controller for family autocomplete
  final TextEditingController _searchController = TextEditingController();
  bool _isOtherPayer = false;
  bool _showFamilyList = false;
  Timer? _debounceTimer;

  // Event list from database
  List<String> _eventOptions = [];

  // Family list for dropdown
  List<Family> _families = [];
  List<Family> _filteredFamilies = [];

  // Track remaining amount for selected event
  final Map<int, double> _eventRemainingMap = {};

  String _selectedPaymentMode = 'Cash';

  @override
  void initState() {
    super.initState();
    _loadFamilies();
    _loadEvents();
    _searchController.addListener(_onSearchChanged);
  }

  void _onSearchChanged() {
    if (_debounceTimer?.isActive ?? false) {
      _debounceTimer!.cancel();
    }
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _filterFamilies(_searchController.text);
    });
  }

  void _filterFamilies(String query) {
    if (!mounted) {
      return;
    }

    setState(() {
      if (query.isEmpty) {
        _filteredFamilies = List.from(_families);
        _showFamilyList = false; // Hide dropdown when empty
      } else {
        final lowercaseQuery = query.toLowerCase();
        _filteredFamilies = _families.where((family) {
          final headName = family.headName.toLowerCase();
          final familyId = family.familyId.toLowerCase();
          return headName.contains(lowercaseQuery) ||
              familyId.contains(lowercaseQuery);
        }).toList();

        // Only show the dropdown if we're actively searching and not already selected
        _showFamilyList =
            !query.contains(" - ") && query != 'Other (Non-registered)';
      }
    });
  }

  // Load events that are marked for common receipts
  Future<void> _loadEvents() async {
    try {
      final db = await _databaseService.database;
      final events = await db.query(
        'events',
        columns: ['event_name'],
        where: 'is_common_receipt_event = ?',
        whereArgs: [1],
        orderBy: 'event_name',
      );

      setState(() {
        _eventOptions = events.map((e) => e['event_name'] as String).toList();
        // Add a default "Other" option
        if (!_eventOptions.contains('Other')) {
          _eventOptions.add('Other');
        }
      });
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error loading events: $e', name: 'ReceiptScreen');
      }
    }
  }

  // Helper function to highlight matching text
  Widget _buildHighlightedText(String text, String query) {
    if (query.isEmpty) {
      return Text(text);
    }

    final lowercaseText = text.toLowerCase();
    final lowercaseQuery = query.toLowerCase();
    final matches = <TextSpan>[];
    int start = 0;

    while (start < text.length) {
      final index = lowercaseText.indexOf(lowercaseQuery, start);
      if (index == -1) {
        matches.add(TextSpan(text: text.substring(start)));
        break;
      }

      if (index > start) {
        matches.add(TextSpan(text: text.substring(start, index)));
      }

      matches.add(TextSpan(
        text: text.substring(index, index + query.length),
        style: const TextStyle(
          backgroundColor: Colors.yellow,
          fontWeight: FontWeight.bold,
        ),
      ));

      start = index + query.length;
    }

    return RichText(
        text: TextSpan(
      style: const TextStyle(color: Colors.black),
      children: matches,
    ));
  }

  Future<void> _loadFamilies() async {
    setState(() => _isLoading = true);
    try {
      final families = await _databaseService.getAllFamilies();
      setState(() {
        _families = families;
        _filteredFamilies = List.from(families);
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error loading families: $e', name: 'ReceiptScreen');
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _familyIdController.dispose();
    _payerNameController.dispose();
    _payerNameFocusNode.dispose();
    _amountController.dispose();
    _bookNoController.dispose();
    _leafNoController.dispose();
    _chequeNoController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _saveReceipt() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Additional validation for "Other" option
    if (_isOtherPayer &&
        (_payerNameController.text.isEmpty ||
            _payerNameController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a name for the non-registered payer'),
          backgroundColor: Colors.red,
        ),
      );
      _payerNameFocusNode.requestFocus();
      return;
    }

    setState(() => _isLoading = true);

    try {
      // For non-registered payers, instead of creating an "OTHER" family,
      // we'll directly execute raw SQL that skips the foreign key constraint check
      if (_isOtherPayer) {
        final db = await _databaseService.database;

        // First, disable foreign key constraints temporarily
        await db.execute('PRAGMA foreign_keys = OFF');

        try {
          // Insert the receipt directly with raw SQL
          await db.rawInsert(
            '''INSERT INTO common_receipt
               (family_id, payer_name, event_name, amount, date, book_no, leaf_no, payment_mode, cheque_no)
               VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)''',
            [
              'EXTERNAL', // Use EXTERNAL instead of OTHER to differentiate
              _payerNameController.text,
              _selectedEventName,
              double.parse(_amountController.text),
              _selectedDate.toIso8601String(),
              _bookNoController.text,
              _leafNoController.text,
              _selectedPaymentMode,
              _chequeNoController.text.isEmpty
                  ? null
                  : _chequeNoController.text,
            ],
          );

          developer.log('Successfully saved receipt for non-registered payer',
              name: 'ReceiptScreen');
        } finally {
          // Re-enable foreign key constraints
          await db.execute('PRAGMA foreign_keys = ON');
        }
      } else {
        // For registered families, use the normal approach
        final receipt = CommonReceipt(
          familyId: _familyIdController.text,
          payerName: _payerNameController.text,
          eventName: _selectedEventName,
          amount: double.parse(_amountController.text),
          date: _selectedDate,
          bookNo: _bookNoController.text,
          leafNo: _leafNoController.text,
          paymentMode: _selectedPaymentMode,
          chequeNo: _chequeNoController.text.isEmpty
              ? null
              : _chequeNoController.text,
        );

        developer.log('Saving common receipt: ${receipt.toMap()}',
            name: 'ReceiptScreen');

        // Use our synchronized transaction for registered families
        await _databaseService.runInTransaction((txn) async {
          await txn.insert('common_receipt', receipt.toMap());
          return true;
        });
      }

      // Reset form after successful save
      _resetForm();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Receipt saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      developer.log('Error saving common receipt',
          name: 'ReceiptScreen', error: e, stackTrace: stackTrace);
      if (kDebugMode) {
        developer.log('ERROR: Failed to save common receipt: $e',
            name: 'ReceiptScreen');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _familyIdController.clear();
    _payerNameController.clear();
    _selectedEventName = null;
    _amountController.clear();
    _selectedDate = DateTime.now();
    _bookNoController.clear();
    _leafNoController.clear();
    _chequeNoController.clear();
    _searchController.clear();
    setState(() {
      _isOtherPayer = false;
      _showFamilyList = false;
      _filteredFamilies =
          []; // Clear filtered results to prevent "No families found" message
    });
  }

  void _selectFamily(Family family) {
    setState(() {
      _searchController.text =
          '${family.familyId} - ${family.headName} (${family.unit ?? "No Unit"})';
      _familyIdController.text = family.familyId;
      _payerNameController.text = family.headName;
      _showFamilyList = false;
      _isOtherPayer = false;
      _filteredFamilies =
          []; // Clear filtered families to prevent "No families found" message
    });
    // Ensure focus is removed to close keyboard
    FocusScope.of(context).unfocus();
  }

  void _selectOtherPayer() {
    setState(() {
      _searchController.text = 'Other (Non-registered)';
      _familyIdController.text = 'OTHER';
      _payerNameController
          .clear(); // Clear first to ensure user enters a new value
      _showFamilyList = false;
      _isOtherPayer = true;
      _filteredFamilies =
          []; // Clear filtered families to prevent "No families found" message
    });
    // Ensure focus is removed to close keyboard
    FocusScope.of(context).unfocus();

    // Focus on the payer name field after a short delay to allow the keyboard to be dismissed properly
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        FocusScope.of(context).requestFocus(_payerNameFocusNode);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter the name of the non-registered payer'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 3),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : Stack(
            children: [
              GestureDetector(
                onTap: () {
                  // Dismiss the dropdown when tapping outside
                  setState(() {
                    _showFamilyList = false;
                  });
                  // Remove focus
                  FocusScope.of(context).unfocus();
                },
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _translate('commonReceiptDetails'),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green.shade800,
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Family Search/Autocomplete
                                TextFormField(
                                  controller: _searchController,
                                  decoration: InputDecoration(
                                    labelText: _translate('searchFamilies'),
                                    prefixIcon: const Icon(
                                        Icons.family_restroom,
                                        color: Colors.blue),
                                    suffixIcon: _searchController
                                            .text.isNotEmpty
                                        ? IconButton(
                                            icon: const Icon(Icons.clear),
                                            onPressed: () {
                                              _searchController.clear();
                                              setState(() {
                                                _familyIdController.clear();
                                                _payerNameController.clear();
                                                _isOtherPayer = false;
                                                _showFamilyList = false;
                                                _filteredFamilies =
                                                    []; // Clear filtered families
                                              });
                                            },
                                          )
                                        : null,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    hintText: _translate('searchFamiliesHint'),
                                  ),
                                  onTap: () {
                                    // If already has a selected value, don't show dropdown
                                    if (_searchController.text
                                            .contains(" - ") ||
                                        _searchController.text ==
                                            'Other (Non-registered)') {
                                      setState(() {
                                        _showFamilyList = false;
                                      });
                                      return;
                                    }

                                    // Otherwise show dropdown with results
                                    setState(() {
                                      _showFamilyList = true;
                                      if (_families.isNotEmpty) {
                                        _filteredFamilies =
                                            List.from(_families);
                                      }
                                    });
                                  },
                                  onChanged: (value) {
                                    // Clear selection if user starts editing again
                                    if (_familyIdController.text.isNotEmpty &&
                                        value != _searchController.text) {
                                      setState(() {
                                        _familyIdController.clear();
                                        _payerNameController.clear();
                                        _isOtherPayer = false;
                                      });
                                    }

                                    // Ensure dropdown appears on first keystroke
                                    if (value.isEmpty) {
                                      setState(() {
                                        _showFamilyList = false;
                                        _filteredFamilies = [];
                                      });
                                    } else if (!value.contains(" - ") &&
                                        value != 'Other (Non-registered)') {
                                      // Only filter if not already selected
                                      _filterFamilies(value);
                                    }
                                  },
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please select a family or "Other"';
                                    }
                                    return null;
                                  },
                                ),

                                // Hidden fields to store actual values
                                Visibility(
                                  visible: false,
                                  child: TextFormField(
                                    controller: _familyIdController,
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // Payer Name
                                TextFormField(
                                  controller: _payerNameController,
                                  focusNode: _payerNameFocusNode,
                                  decoration: InputDecoration(
                                    labelText: _isOtherPayer
                                        ? _translate('payerName')
                                        : _translate('payerName'),
                                    prefixIcon: const Icon(Icons.person,
                                        color: Colors.orange),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  enabled: _isOtherPayer,
                                  validator: (value) {
                                    if (_isOtherPayer &&
                                        (value == null || value.isEmpty)) {
                                      return 'Please enter the payer name';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                // Event Name Dropdown
                                DropdownButtonFormField<String>(
                                  decoration: InputDecoration(
                                    labelText: _translate('eventName'),
                                    prefixIcon: const Icon(Icons.event,
                                        color: Colors.purple),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  value: _selectedEventName,
                                  hint: Text(_translate('selectEvent')),
                                  items: _eventOptions.map((event) {
                                    return DropdownMenuItem<String>(
                                      value: event,
                                      child: Text(event),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedEventName = value;
                                    });
                                  },
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please select an event';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Amount
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    TextFormField(
                                      controller: _amountController,
                                      keyboardType: TextInputType.number,
                                      decoration: InputDecoration(
                                        labelText: _translate('amount'),
                                        prefixIcon: const Icon(
                                            Icons.currency_rupee,
                                            color: Colors.green),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        suffixIcon: _selectedEventName !=
                                                    null &&
                                                (_eventRemainingMap[
                                                            _selectedEventName] ??
                                                        0) >
                                                    0
                                            ? Tooltip(
                                                message: 'Pay full amount',
                                                child: IconButton(
                                                  icon:
                                                      const Icon(Icons.payment),
                                                  onPressed: () {
                                                    final double
                                                        remainingAmount =
                                                        _eventRemainingMap[
                                                                _selectedEventName] ??
                                                            0.0;
                                                    if (remainingAmount > 0) {
                                                      setState(() {
                                                        _amountController.text =
                                                            remainingAmount
                                                                .toString();
                                                      });
                                                    }
                                                  },
                                                ),
                                              )
                                            : null,
                                      ),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return 'Please enter amount';
                                        }
                                        if (double.tryParse(value) == null) {
                                          return 'Please enter a valid number';
                                        }
                                        if (double.parse(value) <= 0) {
                                          return 'Amount must be greater than zero';
                                        }

                                        // Check if amount exceeds remaining amount
                                        if (_selectedEventName != null) {
                                          final double remainingAmount =
                                              _eventRemainingMap[
                                                      _selectedEventName] ??
                                                  0.0;
                                          if (remainingAmount > 0 &&
                                              double.parse(value) >
                                                  remainingAmount) {
                                            return 'Amount exceeds remaining balance (₹$remainingAmount)';
                                          }
                                        }

                                        return null;
                                      },
                                    ),
                                    if (_selectedEventName != null &&
                                        (_eventRemainingMap[
                                                    _selectedEventName] ??
                                                0) >
                                            0)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            top: 8.0, left: 4.0),
                                        child: Text(
                                          'Remaining: ₹${(_eventRemainingMap[_selectedEventName] ?? 0).toStringAsFixed(2)}',
                                          style: TextStyle(
                                            color: Colors.orange.shade800,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 16),

                                // Date selection
                                InkWell(
                                  onTap: () async {
                                    final DateTime? picked =
                                        await showDatePicker(
                                      context: context,
                                      initialDate: _selectedDate,
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(2100),
                                    );
                                    if (picked != null &&
                                        picked != _selectedDate) {
                                      setState(() {
                                        _selectedDate = picked;
                                      });
                                    }
                                  },
                                  child: InputDecorator(
                                    decoration: InputDecoration(
                                      labelText: _translate('date'),
                                      prefixIcon: const Icon(
                                        Icons.calendar_today,
                                        color: Colors.blue,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          DateFormat('dd/MM/yyyy')
                                              .format(_selectedDate),
                                        ),
                                        const Icon(Icons.arrow_drop_down),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Book No
                                TextFormField(
                                  controller: _bookNoController,
                                  decoration: InputDecoration(
                                    labelText: _translate('bookNo'),
                                    prefixIcon: const Icon(Icons.book,
                                        color: Colors.brown),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter book number';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Leaf No
                                TextFormField(
                                  controller: _leafNoController,
                                  decoration: InputDecoration(
                                    labelText: _translate('leafNo'),
                                    prefixIcon: const Icon(Icons.receipt_long,
                                        color: Colors.teal),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter leaf number';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Cheque No (optional)
                                TextFormField(
                                  controller: _chequeNoController,
                                  decoration: InputDecoration(
                                    labelText: 'Cheque No (Optional)',
                                    prefixIcon: const Icon(Icons.receipt,
                                        color: Colors.blue),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    hintText:
                                        'Enter cheque number if applicable',
                                  ),
                                  // No validator since it's optional
                                ),
                                const SizedBox(height: 20),

                                // Payment Mode Selection
                                DropdownButtonFormField<String>(
                                  value: _selectedPaymentMode,
                                  decoration: InputDecoration(
                                    labelText: _translate('paymentMode'),
                                    prefixIcon: const Icon(Icons.payment,
                                        color: Colors.green),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'Cash',
                                      child: Text('Cash'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'UPI',
                                      child: Text('UPI'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _selectedPaymentMode = value;
                                      });
                                    }
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Submit Button
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: ElevatedButton(
                                    onPressed: _isLoading ? null : _saveReceipt,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: _isLoading
                                        ? const CircularProgressIndicator(
                                            color: Colors.white,
                                          )
                                        : Text(
                                            _translate('saveReceipt'),
                                            style: TextStyle(fontSize: 16),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Family search results dropdown
              if (_showFamilyList)
                Positioned(
                  top: 150,
                  left: 16,
                  right: 16,
                  child: Material(
                    elevation: 4,
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: _filteredFamilies.isEmpty ? 60 : 200,
                      child: _filteredFamilies.isEmpty
                          ? ListTile(
                              leading:
                                  const Icon(Icons.add, color: Colors.green),
                              title: const Text('No families found'),
                              subtitle:
                                  const Text('Add as non-registered payer'),
                              onTap: _selectOtherPayer,
                            )
                          : Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Text(
                                    'Select a family',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: _filteredFamilies.length +
                                        1, // +1 for "Other" option
                                    itemBuilder: (context, index) {
                                      if (index == 0) {
                                        // The "Other" option
                                        return ListTile(
                                          leading: const Icon(Icons.person_add,
                                              color: Colors.red),
                                          title: const Text(
                                              'Other (Non-registered)'),
                                          onTap: _selectOtherPayer,
                                        );
                                      }

                                      final family =
                                          _filteredFamilies[index - 1];
                                      return ListTile(
                                        leading: const Icon(
                                            Icons.family_restroom,
                                            color: Colors.blue),
                                        title: _buildHighlightedText(
                                          '${family.familyId} - ${family.headName} (${family.unit ?? "No Unit"})',
                                          _searchController.text,
                                        ),
                                        onTap: () => _selectFamily(family),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
            ],
          );
  }
}

class MemberReceiptForm extends StatefulWidget {
  const MemberReceiptForm({super.key});

  @override
  State<MemberReceiptForm> createState() => _MemberReceiptFormState();
}

class _MemberReceiptFormState extends State<MemberReceiptForm> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _databaseService = DatabaseService();
  bool _isLoading = false;

  // Form controllers
  final TextEditingController _familyIdController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _bookNoController = TextEditingController();
  final TextEditingController _leafNoController = TextEditingController();

  // Search controller for family autocomplete
  final TextEditingController _searchController = TextEditingController();
  bool _showFamilyList = false;
  Timer? _debounceTimer;

  // Lists for dropdowns
  List<Family> _families = [];
  List<Family> _filteredFamilies = [];
  List<Event> _events = [];
  Map<int, String> _eventMap = {};

  // Variables for selected events and amounts
  final Set<int> _selectedEventIds = {};
  Map<int, double> _eventRemainingMap = {};
  final Map<int, TextEditingController> _eventAmountControllers = {};

  // Family debt payment
  bool _includeDebt = false;

  double _pureRegistrationDebt = 0.0; // Separate registration debt
  final TextEditingController _debtAmountController = TextEditingController();

  // Total to pay
  double _totalToPay = 0.0;

  String _selectedPaymentMode = 'Cash';

  // Helper function to get translations
  String _translate(String key) {
    final translations = {
      'en': {
        'paymentReceipt': 'Payment Receipt',
        'familyIdHeadName': 'Family ID / Head Name',
        'selectEventsTo': 'Select Events to Pay:',
        'date': 'Date',
        'bookNo': 'Book No',
        'leafNo': 'Leaf No',
        'totalAmountToPay': 'Total Amount to Pay:',
        'payAdditionalDebt': 'Pay Additional Debt:',
        'includeAdditionalDebt': 'Include Additional Debt',
        'registrationDebt': 'Registration Debt:',
        'payment': 'Payment:',
        'remainingDebt': 'Remaining Debt:',
        'paymentMode': 'Payment Mode',
        'saveReceipt': 'Save Receipt',
        'searchFamilies': 'Family ID / Head Name',
        'searchFamiliesHint': 'Type to search families',
        'selectFamily': 'Please select a family',
        'enterBookNumber': 'Please enter book number',
        'enterLeafNumber': 'Please enter leaf number',
        'enterPaymentAmount': 'Enter amount',
        'mustBeGreaterThanZero': 'Must be > 0',
        'exceedsRemaining': 'Exceeds remaining',
        'exceedsDebt': 'Exceeds debt',
        'invalidNumberShort': 'Invalid number',
      },
      'ml': {
        'paymentReceipt': 'പേയ്മെന്റ് രസീത്',
        'familyIdHeadName': 'കുടുംബ ഐഡി / തലവന്റെ പേര്',
        'selectEventsTo': 'പണമടയ്ക്കാനുള്ള ഇവന്റുകൾ തിരഞ്ഞെടുക്കുക:',
        'date': 'തീയതി',
        'bookNo': 'ബുക്ക് നമ്പർ',
        'leafNo': 'ലീഫ് നമ്പർ',
        'totalAmountToPay': 'മൊത്തം പണമടയ്ക്കേണ്ട തുക:',
        'payAdditionalDebt': 'അധിക കടം അടയ്ക്കുക:',
        'includeAdditionalDebt': 'അധിക കടം ഉൾപ്പെടുത്തുക',
        'registrationDebt': 'രജിസ്ട്രേഷൻ കടം:',
        'payment': 'പേയ്മെന്റ്:',
        'remainingDebt': 'ബാക്കിയുള്ള കടം:',
        'paymentMode': 'പേയ്മെന്റ് മോഡ്',
        'saveReceipt': 'രസീത് സേവ് ചെയ്യുക',
        'searchFamilies': 'കുടുംബ ഐഡി / തലവന്റെ പേര്',
        'searchFamiliesHint': 'കുടുംബങ്ങൾ തിരയാൻ ടൈപ്പ് ചെയ്യുക',
        'selectFamily': 'ദയവായി ഒരു കുടുംബം തിരഞ്ഞെടുക്കുക',
        'enterBookNumber': 'ദയവായി ബുക്ക് നമ്പർ നൽകുക',
        'enterLeafNumber': 'ദയവായി ലീഫ് നമ്പർ നൽകുക',
        'enterPaymentAmount': 'തുക നൽകുക',
        'mustBeGreaterThanZero': '0 നേക്കാൾ കൂടുതലായിരിക്കണം',
        'exceedsRemaining': 'ബാക്കിയുള്ളത് കവിയുന്നു',
        'exceedsDebt': 'കടം കവിയുന്നു',
        'invalidNumberShort': 'അസാധുവായ നമ്പർ',
      }
    };
    return translations[
            context.read<LanguageProvider>().isEnglish ? 'en' : 'ml']?[key] ??
        key;
  }

  @override
  void initState() {
    super.initState();
    _loadFamilies();
    _loadEvents();
    _searchController.addListener(_onSearchChanged);

    // Add listeners to update total whenever amount changes
    _debtAmountController.addListener(_updateTotalToPay);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _familyIdController.dispose();
    _amountController.dispose();
    _bookNoController.dispose();
    _leafNoController.dispose();
    _searchController.dispose();
    _debtAmountController.dispose();

    // Dispose all event amount controllers
    for (var controller in _eventAmountControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      _filterFamilies(_searchController.text);
    });
  }

  void _filterFamilies(String query) {
    if (!mounted) return;

    setState(() {
      if (query.isEmpty) {
        _filteredFamilies = List.from(_families);
        _showFamilyList = false;
      } else {
        final lowercaseQuery = query.toLowerCase();
        _filteredFamilies = _families.where((family) {
          final headName = family.headName.toLowerCase();
          final familyId = family.familyId.toLowerCase();
          return headName.contains(lowercaseQuery) ||
              familyId.contains(lowercaseQuery);
        }).toList();
        _showFamilyList = !query.contains(" - ");
      }
    });
  }

  Future<void> _loadFamilies() async {
    setState(() => _isLoading = true);
    try {
      final families = await _databaseService.getAllFamilies();
      setState(() {
        _families = families;
        _filteredFamilies = List.from(families);
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode)
        developer.log('Error loading families: $e', name: 'ReceiptScreen');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    try {
      final events = await _databaseService.getAllEvents();
      setState(() {
        _events = events;
        _eventMap = {for (var event in events) event.eventId!: event.eventName};
        // Initialize amount controllers for each event
        for (var event in events) {
          if (event.eventId != null) {
            final controller = TextEditingController();
            controller.addListener(_updateTotalToPay);
            _eventAmountControllers[event.eventId!] = controller;
          }
        }
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode)
        developer.log('Error loading events: $e', name: 'ReceiptScreen');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadFamilyEventAssignments(String familyId) async {
    try {
      final db = await _databaseService.database;

      if (kDebugMode)
        developer.log('Loading event assignments for family: $familyId',
            name: 'ReceiptScreen');
      developer.log('Loading event assignments for family: $familyId',
          name: 'ReceiptScreen');

      // Get event assignments - exclude converted events
      final assignments = await db.query(
        'event_assignment',
        where:
            'family_id = ? AND is_paid = 0 AND (is_converted IS NULL OR is_converted = 0)',
        whereArgs: [familyId],
      );

      if (kDebugMode)
        developer.log('Found ${assignments.length} unpaid event assignments',
            name: 'ReceiptScreen');
      developer.log('Found ${assignments.length} unpaid event assignments',
          name: 'ReceiptScreen');

      // Calculate total event debt
      double totalEventDebt = 0.0;
      Map<int, double> eventDebts = {};

      for (var assignment in assignments) {
        final eventId = assignment['event_id'] as int;
        final remaining = assignment['remaining'] as double;
        eventDebts[eventId] = remaining;
        totalEventDebt += remaining;
      }

      // Get family debt
      final families = await db.query(
        'family',
        columns: ['debt'],
        where: 'family_id = ?',
        whereArgs: [familyId],
      );

      double totalFamilyDebt = 0.0;
      if (families.isNotEmpty) {
        totalFamilyDebt = families.first['debt'] as double;
      }

      // Pure registration debt is total family debt minus event debts
      double registrationDebt = totalFamilyDebt - totalEventDebt;
      // Ensure it doesn't go negative due to calculation errors
      registrationDebt = registrationDebt > 0 ? registrationDebt : 0;

      setState(() {
        _eventRemainingMap = eventDebts;
        // totalFamilyDebt calculated but not stored
        _pureRegistrationDebt = registrationDebt;
        _debtAmountController.text =
            registrationDebt > 0 ? registrationDebt.toString() : "";

        // Clear previously selected events
        _selectedEventIds.clear();

        // Reset all amount controllers
        for (var controller in _eventAmountControllers.values) {
          controller.text = '';
        }
      });
    } catch (e) {
      if (kDebugMode)
        developer.log('Error loading family event assignments: $e',
            name: 'ReceiptScreen');
    }
  }

  void _selectFamily(Family family) {
    setState(() {
      _searchController.text =
          '${family.familyId} - ${family.headName} (${family.unit ?? "No Unit"})';
      _familyIdController.text = family.familyId;
      _showFamilyList = false;
      _selectedEventIds.clear();
      _includeDebt = false;
      _totalToPay = 0.0;
    });
    _loadFamilyEventAssignments(family.familyId);
    // Ensure focus is removed
    FocusScope.of(context).unfocus();
  }

  Future<void> _saveReceipt() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Check if at least one event is selected or debt is included
    if (_selectedEventIds.isEmpty && !_includeDebt) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Please select at least one event or include debt payment'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // Run everything in a single transaction
      await _databaseService.runInTransaction((txn) async {
        // Get family head name
        final familyResult = await txn.query(
          'family',
          columns: ['head_name'],
          where: 'family_id = ?',
          whereArgs: [_familyIdController.text],
        );

        if (familyResult.isEmpty) {
          throw Exception('Family not found');
        }

        final familyHeadName = familyResult.first['head_name'] as String;
        if (kDebugMode)
          developer.log('DEBUG: Fetched family head name: $familyHeadName',
              name: 'ReceiptScreen'); // Debug log

        if (familyHeadName.isEmpty) {
          throw Exception('Family head name is empty');
        }

        // Process each selected event
        for (var eventId in _selectedEventIds) {
          final eventAmount =
              double.parse(_eventAmountControllers[eventId]!.text);
          if (eventAmount <= 0) continue; // Skip if amount is 0 or negative

          // Create the receipt map directly to ensure all fields are included
          final receiptMap = {
            'family_id': _familyIdController.text,
            'family_name': "", // Empty string for family_name
            'member_name':
                familyHeadName, // Save family head name in member_name
            'event_id': eventId,
            'event_name': _eventMap[eventId]!,
            'amount': eventAmount,
            'date': _selectedDate.toIso8601String(),
            'book_no': _bookNoController.text,
            'leaf_no': _leafNoController.text,
            'payment_mode': _selectedPaymentMode,
          };

          if (kDebugMode)
            developer.log('DEBUG: Creating receipt with data: $receiptMap',
                name: 'ReceiptScreen'); // Debug log

          // Insert receipt with family head's name
          final result = await txn.insert('member_receipts', receiptMap);
          if (kDebugMode)
            developer.log('DEBUG: Receipt inserted with ID: $result',
                name: 'ReceiptScreen'); // Debug log

          // Update event_assignment for this family and event
          await txn.rawUpdate(
            '''UPDATE event_assignment 
               SET remaining = CASE 
                 WHEN remaining - ? <= 0 THEN 0 
                 ELSE remaining - ? 
               END,
               is_paid = CASE 
                 WHEN remaining - ? <= 0 THEN 1 
                 ELSE 0 
               END
               WHERE family_id = ? AND event_id = ?''',
            [
              eventAmount,
              eventAmount,
              eventAmount,
              _familyIdController.text,
              eventId,
            ],
          );

          // Update family debt to reflect event payment
          await txn.rawUpdate(
            'UPDATE family SET debt = CASE WHEN debt - ? < 0 THEN 0 ELSE debt - ? END WHERE family_id = ?',
            [eventAmount, eventAmount, _familyIdController.text],
          );
        }

        // Process debt payment if included
        if (_includeDebt && double.parse(_debtAmountController.text) > 0) {
          final debtAmount = double.parse(_debtAmountController.text);

          // For debt payment, use common_receipt table instead of member_receipts
          // to avoid foreign key constraint with event_id
          await txn.insert('common_receipt', {
            'family_id': _familyIdController.text,
            'payer_name': familyHeadName, // Use the actual head name
            'event_name': 'Registration Debt Payment',
            'amount': debtAmount,
            'date': _selectedDate.toIso8601String(),
            'book_no': _bookNoController.text,
            'leaf_no': _leafNoController.text,
            'payment_mode': _selectedPaymentMode,
          });

          // Update family debt
          await txn.rawUpdate(
            'UPDATE family SET debt = CASE WHEN debt - ? < 0 THEN 0 ELSE debt - ? END WHERE family_id = ?',
            [debtAmount, debtAmount, _familyIdController.text],
          );
        }

        return true;
      });

      // Reset form
      _resetForm();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Receipt(s) saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e, stackTrace) {
      developer.log('Error saving member receipt',
          name: 'ReceiptScreen', error: e, stackTrace: stackTrace);
      if (kDebugMode)
        developer.log('ERROR: Failed to save member receipt: $e',
            name: 'ReceiptScreen');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _familyIdController.clear();
    _selectedEventIds.clear();
    _includeDebt = false;
    // Reset family debt calculation
    _pureRegistrationDebt = 0.0;
    _debtAmountController.clear();
    _amountController.clear();
    _selectedDate = DateTime.now();
    _bookNoController.clear();
    _leafNoController.clear();
    _searchController.clear();
    setState(() {
      _showFamilyList = false;
      _totalToPay = 0.0;
      // Reset all event amount controllers
      for (var controller in _eventAmountControllers.values) {
        controller.text = '';
      }
    });
  }

  // Calculate and update total to pay
  void _updateTotalToPay() {
    double total = 0.0;

    // Add event amounts
    for (var eventId in _selectedEventIds) {
      final controller = _eventAmountControllers[eventId];
      if (controller != null && controller.text.isNotEmpty) {
        final amount = double.tryParse(controller.text) ?? 0.0;
        total += amount;
      }
    }

    // Add debt amount if included
    if (_includeDebt && _debtAmountController.text.isNotEmpty) {
      final debtAmount = double.tryParse(_debtAmountController.text) ?? 0.0;
      total += debtAmount;
    }

    setState(() {
      _totalToPay = total;
    });
  }

  // Helper function to highlight matching text
  Widget _buildHighlightedText(String text, String query) {
    if (query.isEmpty) return Text(text);

    final lowercaseText = text.toLowerCase();
    final lowercaseQuery = query.toLowerCase();
    final matches = <TextSpan>[];
    int start = 0;

    while (start < text.length) {
      final index = lowercaseText.indexOf(lowercaseQuery, start);
      if (index == -1) {
        matches.add(TextSpan(text: text.substring(start)));
        break;
      }

      if (index > start) {
        matches.add(TextSpan(text: text.substring(start, index)));
      }

      matches.add(TextSpan(
        text: text.substring(index, index + query.length),
        style: const TextStyle(
          backgroundColor: Colors.yellow,
          fontWeight: FontWeight.bold,
        ),
      ));

      start = index + query.length;
    }

    return RichText(
        text: TextSpan(
      style: const TextStyle(color: Colors.black),
      children: matches,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
        ? const Center(child: CircularProgressIndicator())
        : Stack(
            children: [
              GestureDetector(
                onTap: () {
                  // Dismiss the dropdown when tapping outside
                  setState(() {
                    _showFamilyList = false;
                  });
                  // Remove focus
                  FocusScope.of(context).unfocus();
                },
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Card(
                          elevation: 4,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _translate('paymentReceipt'),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.purple.shade800,
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Family Search/Autocomplete
                                TextFormField(
                                  controller: _searchController,
                                  decoration: InputDecoration(
                                    labelText: _translate('searchFamilies'),
                                    prefixIcon: const Icon(
                                        Icons.family_restroom,
                                        color: Colors.blue),
                                    suffixIcon:
                                        _searchController.text.isNotEmpty
                                            ? IconButton(
                                                icon: const Icon(Icons.clear),
                                                onPressed: () {
                                                  _searchController.clear();
                                                  setState(() {
                                                    _familyIdController.clear();
                                                    _showFamilyList = false;
                                                    _selectedEventIds.clear();
                                                    _includeDebt = false;
                                                  });
                                                },
                                              )
                                            : null,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    hintText: _translate('searchFamiliesHint'),
                                  ),
                                  onTap: () {
                                    // If already has a selected value, don't show dropdown
                                    if (_searchController.text
                                        .contains(" - ")) {
                                      setState(() {
                                        _showFamilyList = false;
                                      });
                                      return;
                                    }

                                    // Otherwise show dropdown with results
                                    setState(() {
                                      _showFamilyList = true;
                                      if (_families.isNotEmpty) {
                                        _filteredFamilies =
                                            List.from(_families);
                                      }
                                    });
                                  },
                                  onChanged: (value) {
                                    // Clear selection if user starts editing again
                                    if (_familyIdController.text.isNotEmpty &&
                                        value != _searchController.text) {
                                      setState(() {
                                        _familyIdController.clear();
                                        _selectedEventIds.clear();
                                        _includeDebt = false;
                                      });
                                    }

                                    // Ensure dropdown appears on first keystroke
                                    if (value.isEmpty) {
                                      setState(() {
                                        _showFamilyList = false;
                                      });
                                    } else if (!value.contains(" - ")) {
                                      _filterFamilies(value);
                                    }
                                  },
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please select a family';
                                    }
                                    return null;
                                  },
                                ),

                                // Hidden field to store actual family ID
                                Visibility(
                                  visible: false,
                                  child: TextFormField(
                                    controller: _familyIdController,
                                  ),
                                ),

                                const SizedBox(height: 16),

                                // Events Selection Section
                                if (_familyIdController.text.isNotEmpty)
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.event,
                                              color: Colors.purple),
                                          const SizedBox(width: 8),
                                          Text(
                                            _translate('selectEventsTo'),
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.purple.shade800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                              color: Colors.grey.shade300),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxHeight: _events.where((e) {
                                                      if (e.eventId == null) {
                                                        return false;
                                                      }
                                                      final remaining =
                                                          _eventRemainingMap[
                                                                  e.eventId] ??
                                                              0.0;
                                                      return remaining > 0;
                                                    }).length >
                                                    3
                                                ? 200
                                                : double.infinity,
                                          ),
                                          child: ListView.builder(
                                            shrinkWrap: true,
                                            physics: _events.where((e) {
                                                      if (e.eventId == null) {
                                                        return false;
                                                      }
                                                      final remaining =
                                                          _eventRemainingMap[
                                                                  e.eventId] ??
                                                              0.0;
                                                      return remaining > 0;
                                                    }).length >
                                                    3
                                                ? const AlwaysScrollableScrollPhysics()
                                                : const NeverScrollableScrollPhysics(),
                                            itemCount: _events.length,
                                            itemBuilder: (context, index) {
                                              final event = _events[index];
                                              if (event.eventId == null) {
                                                return const SizedBox.shrink();
                                              }

                                              final remaining =
                                                  _eventRemainingMap[
                                                          event.eventId] ??
                                                      0.0;
                                              // Only show events that have remaining amounts
                                              if (remaining <= 0) {
                                                return const SizedBox.shrink();
                                              }

                                              return CheckboxListTile(
                                                title: Text(event.eventName),
                                                subtitle: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      'Remaining: ₹${remaining.toStringAsFixed(2)}',
                                                      style: TextStyle(
                                                        color: Colors
                                                            .grey.shade700,
                                                      ),
                                                    ),
                                                    Text(
                                                      'Created: ${DateFormat('dd/MM/yyyy').format(event.eventDate)}',
                                                      style: TextStyle(
                                                        color: Colors
                                                            .grey.shade600,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                secondary: SizedBox(
                                                  width: 120,
                                                  child: TextFormField(
                                                    controller:
                                                        _eventAmountControllers[
                                                            event.eventId],
                                                    keyboardType:
                                                        TextInputType.number,
                                                    decoration:
                                                        const InputDecoration(
                                                      labelText: 'Amount',
                                                      prefixText: '₹',
                                                      isDense: true,
                                                    ),
                                                    enabled: _selectedEventIds
                                                        .contains(
                                                            event.eventId),
                                                    validator: (value) {
                                                      if (!_selectedEventIds
                                                          .contains(
                                                              event.eventId)) {
                                                        return null;
                                                      }
                                                      if (value == null ||
                                                          value.isEmpty) {
                                                        return 'Enter amount';
                                                      }
                                                      final amount =
                                                          double.tryParse(
                                                              value);
                                                      if (amount == null) {
                                                        return 'Invalid number';
                                                      }
                                                      if (amount <= 0) {
                                                        return 'Must be > 0';
                                                      }
                                                      if (amount > remaining) {
                                                        return 'Exceeds remaining';
                                                      }
                                                      return null;
                                                    },
                                                  ),
                                                ),
                                                value: _selectedEventIds
                                                    .contains(event.eventId),
                                                onChanged: (selected) {
                                                  setState(() {
                                                    if (selected!) {
                                                      _selectedEventIds
                                                          .add(event.eventId!);
                                                      // Set default amount to remaining
                                                      _eventAmountControllers[
                                                                  event.eventId]
                                                              ?.text =
                                                          remaining.toString();
                                                    } else {
                                                      _selectedEventIds.remove(
                                                          event.eventId!);
                                                      _eventAmountControllers[
                                                              event.eventId]
                                                          ?.clear();
                                                    }
                                                  });
                                                  _updateTotalToPay();
                                                },
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),

                                const SizedBox(height: 16),

                                // Date selection
                                InkWell(
                                  onTap: () async {
                                    final DateTime? picked =
                                        await showDatePicker(
                                      context: context,
                                      initialDate: _selectedDate,
                                      firstDate: DateTime(2000),
                                      lastDate: DateTime(2100),
                                    );
                                    if (picked != null &&
                                        picked != _selectedDate) {
                                      setState(() {
                                        _selectedDate = picked;
                                      });
                                    }
                                  },
                                  child: InputDecorator(
                                    decoration: InputDecoration(
                                      labelText: _translate('date'),
                                      prefixIcon: const Icon(
                                        Icons.calendar_today,
                                        color: Colors.blue,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          DateFormat('dd/MM/yyyy')
                                              .format(_selectedDate),
                                        ),
                                        const Icon(Icons.arrow_drop_down),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Book No
                                TextFormField(
                                  controller: _bookNoController,
                                  decoration: InputDecoration(
                                    labelText: _translate('bookNo'),
                                    prefixIcon: const Icon(Icons.book,
                                        color: Colors.brown),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter book number';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Leaf No
                                TextFormField(
                                  controller: _leafNoController,
                                  decoration: InputDecoration(
                                    labelText: _translate('leafNo'),
                                    prefixIcon: const Icon(Icons.receipt_long,
                                        color: Colors.teal),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Please enter leaf number';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 20),

                                // Total to pay display
                                if (_totalToPay > 0)
                                  Container(
                                    padding: const EdgeInsets.all(16.0),
                                    decoration: BoxDecoration(
                                      color: Colors.purple.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: Colors.purple.shade200),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          _translate('totalAmountToPay'),
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.purple.shade800,
                                          ),
                                        ),
                                        Text(
                                          '₹${_totalToPay.toStringAsFixed(2)}',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.green.shade800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 20),

                                // Debt Payment Option
                                if (_pureRegistrationDebt > 0)
                                  Column(
                                    children: [
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          const Icon(
                                              Icons.account_balance_wallet,
                                              color: Colors.orange),
                                          const SizedBox(width: 8),
                                          Text(
                                            _translate('payAdditionalDebt'),
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.orange.shade800,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                              color: Colors.grey.shade300),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Column(
                                          children: [
                                            CheckboxListTile(
                                              title: Text(_translate(
                                                  'includeAdditionalDebt')),
                                              subtitle: Text(
                                                  '${_translate('registrationDebt')} ₹${_pureRegistrationDebt.toStringAsFixed(2)}'),
                                              secondary: SizedBox(
                                                width: 120,
                                                child: TextFormField(
                                                  controller:
                                                      _debtAmountController,
                                                  keyboardType:
                                                      TextInputType.number,
                                                  decoration:
                                                      const InputDecoration(
                                                    labelText: 'Amount',
                                                    prefixText: '₹',
                                                    isDense: true,
                                                  ),
                                                  enabled: _includeDebt,
                                                  validator: (value) {
                                                    if (!_includeDebt) {
                                                      return null;
                                                    }
                                                    if (value == null ||
                                                        value.isEmpty) {
                                                      return 'Enter amount';
                                                    }
                                                    final amount =
                                                        double.tryParse(value);
                                                    if (amount == null) {
                                                      return 'Invalid number';
                                                    }
                                                    if (amount <= 0) {
                                                      return 'Must be > 0';
                                                    }
                                                    if (amount >
                                                        _pureRegistrationDebt) {
                                                      return 'Exceeds debt';
                                                    }
                                                    return null;
                                                  },
                                                ),
                                              ),
                                              value: _includeDebt,
                                              onChanged: (selected) {
                                                setState(() {
                                                  _includeDebt = selected!;
                                                  if (_includeDebt) {
                                                    // Set default amount to full registration debt
                                                    _debtAmountController.text =
                                                        _pureRegistrationDebt
                                                            .toString();
                                                  } else {
                                                    _debtAmountController
                                                        .clear();
                                                  }
                                                });
                                                _updateTotalToPay();
                                              },
                                            ),
                                            if (_includeDebt &&
                                                _debtAmountController
                                                    .text.isNotEmpty)
                                              Padding(
                                                padding:
                                                    const EdgeInsets.fromLTRB(
                                                        16, 0, 16, 16),
                                                child: Column(
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(_translate(
                                                            'registrationDebt')),
                                                        Text(
                                                          '₹${_pureRegistrationDebt.toStringAsFixed(2)}',
                                                          style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors
                                                                .red.shade700,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(_translate(
                                                            'payment')),
                                                        Text(
                                                          '₹${(double.tryParse(_debtAmountController.text) ?? 0).toStringAsFixed(2)}',
                                                          style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors
                                                                .green.shade700,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceBetween,
                                                      children: [
                                                        Text(_translate(
                                                            'remainingDebt')),
                                                        Text(
                                                          '₹${(_pureRegistrationDebt - (double.tryParse(_debtAmountController.text) ?? 0)).toStringAsFixed(2)}',
                                                          style: TextStyle(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: Colors.orange
                                                                .shade700,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),

                                const SizedBox(height: 16),

                                // Payment Mode Selection
                                DropdownButtonFormField<String>(
                                  value: _selectedPaymentMode,
                                  decoration: InputDecoration(
                                    labelText: _translate('payment'),
                                    prefixIcon: const Icon(Icons.payment,
                                        color: Colors.green),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'Cash',
                                      child: Text('Cash'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'UPI',
                                      child: Text('UPI'),
                                    ),
                                  ],
                                  onChanged: (value) {
                                    if (value != null) {
                                      setState(() {
                                        _selectedPaymentMode = value;
                                      });
                                    }
                                  },
                                ),
                                const SizedBox(height: 16),

                                // Submit Button
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: ElevatedButton(
                                    onPressed: _isLoading ? null : _saveReceipt,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: const Color.fromARGB(
                                          255, 76, 175, 80),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: _isLoading
                                        ? const CircularProgressIndicator(
                                            color: Colors.white,
                                          )
                                        : Text(
                                            _translate('saveReceipt'),
                                            style: TextStyle(fontSize: 16),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Family search results dropdown
              if (_showFamilyList)
                Positioned(
                  top: 150,
                  left: 16,
                  right: 16,
                  child: Material(
                    elevation: 4,
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      height: _filteredFamilies.isEmpty ? 60 : 200,
                      child: _filteredFamilies.isEmpty
                          ? const ListTile(
                              leading:
                                  Icon(Icons.search_off, color: Colors.grey),
                              title: Text('No families found'),
                              subtitle: Text('Try a different search term'),
                            )
                          : Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Text(
                                    'Select a family',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: ListView.builder(
                                    itemCount: _filteredFamilies.length,
                                    itemBuilder: (context, index) {
                                      final family = _filteredFamilies[index];
                                      return ListTile(
                                        leading: const Icon(
                                            Icons.family_restroom,
                                            color: Colors.blue),
                                        title: _buildHighlightedText(
                                          '${family.familyId} - ${family.headName} (${family.unit ?? "No Unit"})',
                                          _searchController.text,
                                        ),
                                        onTap: () => _selectFamily(family),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
            ],
          );
  }
}
