import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../services/database_service.dart';
import '../models/receipt.dart';
import '../screens/settings_screen.dart';
import '../utils/keyboard_navigation_helper.dart';

class BankScreen extends StatefulWidget {
  const BankScreen({super.key});

  @override
  State<BankScreen> createState() => _BankScreenState();
}

class _BankScreenState extends State<BankScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final _keyboardHelper = KeyboardNavigationHelper();
  bool _isLoading = false;
  int _selectedTab = 0; // 0 for withdrawal, 1 for deposit

  // Translations map made static const for better performance
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'bankManagement': 'Bank Management',
      'refreshHistory': 'Refresh History',
      'goToDashboard': 'Go to Dashboard',
      'loading': 'Loading...',
      'withdrawal': 'Withdrawal',
      'deposit': 'Deposit',
      'newWithdrawal': 'New Withdrawal',
      'newDeposit': 'New Deposit',
      'payerName': 'Payer Name',
      'enterPayerName': 'Please enter payer name',
      'bank': 'Bank',
      'amount': 'Amount',
      'enterAmount': 'Please enter amount',
      'invalidNumber': 'Please enter a valid number',
      'date': 'Date',
      'bookNo': 'Book No',
      'enterBookNo': 'Please enter book number',
      'leafNo': 'Leaf No',
      'enterLeafNo': 'Please enter leaf number',
      'saveWithdrawal': 'Save Withdrawal',
      'withdrawalSaved': 'Withdrawal saved successfully',
      'errorSavingWithdrawal': 'Error saving withdrawal',
      'name': 'Name',
      'enterName': 'Please enter name',
      'voucherNo': 'Voucher No',
      'enterVoucherNo': 'Please enter voucher number',
      'saveDeposit': 'Save Deposit',
      'depositSaved': 'Deposit saved successfully',
      'errorSavingDeposit': 'Error saving deposit',
      'withdrawalHistory': 'Withdrawal History',
      'depositHistory': 'Deposit History',
      'fromDate': 'From Date',
      'toDate': 'To Date',
      'clearFilter': 'Clear filter',
      'noWithdrawalHistory': 'No withdrawal history',
      'noDepositHistory': 'No deposit history',
      'unknown': 'Unknown',
      'errorLoadingHistory': 'Error loading history',
      'initializationRequired': 'Bank Initialization Required',
      'pleaseInitializeBank':
          'Please initialize the {bank} account in the settings page before making any transactions.',
      'goToSettings': 'Go to Settings',
      'cancel': 'Cancel'
    },
    'ml': {
      'bankManagement': 'ബാങ്ക് മാനേജ്മെന്റ്',
      'refreshHistory': 'ചരിത്രം പുതുക്കുക',
      'goToDashboard': 'ഡാഷ്ബോർഡിലേക്ക് പോകുക',
      'loading': 'ലോഡിംഗ്...',
      'withdrawal': 'പിൻവലിക്കൽ',
      'deposit': 'നിക്ഷേപം',
      'newWithdrawal': 'പുതിയ പിൻവലിക്കൽ',
      'newDeposit': 'പുതിയ നിക്ഷേപം',
      'payerName': 'പേയർ പേര്',
      'enterPayerName': 'പേയർ പേര് നൽകുക',
      'bank': 'ബാങ്ക്',
      'amount': 'തുക',
      'enterAmount': 'തുക നൽകുക',
      'invalidNumber': 'സാധുവായ നമ്പർ നൽകുക',
      'date': 'തീയതി',
      'bookNo': 'ബുക്ക് നമ്പർ',
      'enterBookNo': 'ബുക്ക് നമ്പർ നൽകുക',
      'leafNo': 'ലീഫ് നമ്പർ',
      'enterLeafNo': 'ലീഫ് നമ്പർ നൽകുക',
      'saveWithdrawal': 'പിൻവലിക്കൽ സേവ് ചെയ്യുക',
      'withdrawalSaved': 'പിൻവലിക്കൽ വിജയകരമായി സേവ് ചെയ്തു',
      'errorSavingWithdrawal': 'പിൻവലിക്കൽ സേവ് ചെയ്യുന്നതിൽ പിശക്',
      'name': 'പേര്',
      'enterName': 'പേര് നൽകുക',
      'voucherNo': 'വൗച്ചർ നമ്പർ',
      'enterVoucherNo': 'വൗച്ചർ നമ്പർ നൽകുക',
      'saveDeposit': 'നിക്ഷേപം സേവ് ചെയ്യുക',
      'depositSaved': 'നിക്ഷേപം വിജയകരമായി സേവ് ചെയ്തു',
      'errorSavingDeposit': 'നിക്ഷേപം സേവ് ചെയ്യുന്നതിൽ പിശക്',
      'withdrawalHistory': 'പിൻവലിക്കൽ ചരിത്രം',
      'depositHistory': 'നിക്ഷേപ ചരിത്രം',
      'fromDate': 'തീയതി മുതൽ',
      'toDate': 'തീയതി വരെ',
      'clearFilter': 'ഫിൽട്ടർ മായ്ക്കുക',
      'noWithdrawalHistory': 'പിൻവലിക്കൽ ചരിത്രം ഒന്നുമില്ല',
      'noDepositHistory': 'നിക്ഷേപ ചരിത്രം ഒന്നുമില്ല',
      'unknown': 'അജ്ഞാതം',
      'errorLoadingHistory': 'ചരിത്രം ലോഡ് ചെയ്യുന്നതിൽ പിശക്',
      'initializationRequired': 'ബാങ്ക് ഇനിഷ്യലൈസേഷൻ ആവശ്യമാണ്',
      'pleaseInitializeBank':
          'ഏതെങ്കിലും ഇടപാടുകൾ നടത്തുന്നതിന് മുമ്പ് ക്രമീകരണങ്ങൾ പേജിൽ {bank} അക്കൗണ്ട് ഇനിഷ്യലൈസ് ചെയ്യുക.',
      'goToSettings': 'ക്രമീകരണങ്ങളിലേക്ക് പോകുക',
      'cancel': 'റദ്ദാക്കുക'
    }
  };

  // Helper function to get translations
  String _translate(String key) {
    return _translations[
            Provider.of<LanguageProvider>(context, listen: false).isEnglish
                ? 'en'
                : 'ml']?[key] ??
        key;
  }

  // Date filters
  DateTime? _startDate;
  DateTime? _endDate;

  // Withdrawal form controllers
  final _withdrawalFormKey = GlobalKey<FormState>();
  final _payerNameController = TextEditingController();
  String _selectedBank = 'SBI';
  final _amountController = TextEditingController();
  DateTime _withdrawalDate = DateTime.now();
  final _bookNoController = TextEditingController();
  final _leafNoController = TextEditingController();
  final _withdrawalChequeNoController = TextEditingController();

  // Deposit form controllers
  final _depositFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _voucherNoController = TextEditingController();
  String _selectedDepositBank = 'SBI';
  final _depositAmountController = TextEditingController();
  DateTime _depositDate = DateTime.now();
  final _depositChequeNoController = TextEditingController();

  // History lists
  List<CommonReceipt> _withdrawalHistory = [];
  List<Map<String, dynamic>> _depositHistory = [];

  @override
  void initState() {
    super.initState();

    // Initialize keyboard navigation: 4 buttons (save withdrawal, save deposit, 2 tabs), 6 text fields
    _keyboardHelper.initialize(buttonCount: 4, textFieldCount: 6);

    // Set default dates
    _startDate = DateTime.now().subtract(const Duration(days: 30));
    _endDate = DateTime.now();
    _loadHistory();
  }

  @override
  void dispose() {
    _keyboardHelper.dispose();
    _payerNameController.dispose();
    _amountController.dispose();
    _bookNoController.dispose();
    _leafNoController.dispose();
    _withdrawalChequeNoController.dispose();
    _nameController.dispose();
    _voucherNoController.dispose();
    _depositAmountController.dispose();
    _depositChequeNoController.dispose();
    super.dispose();
  }

  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Save withdrawal button
        if (!_isLoading && _selectedTab == 0) _showWithdrawalConfirmation();
        break;
      case 1: // Save deposit button
        if (!_isLoading && _selectedTab == 1) _showDepositConfirmation();
        break;
      case 2: // Withdrawal tab
        setState(() => _selectedTab = 0);
        break;
      case 3: // Deposit tab
        setState(() => _selectedTab = 1);
        break;
    }
  }

  void _onTextFieldActivated(int index) {
    if (_selectedTab == 0) {
      // Withdrawal form
      switch (index) {
        case 0: // Payer name field
        case 1: // Amount field
        case 2: // Book no field
        case 3: // Leaf no field
          if (!_isLoading) _showWithdrawalConfirmation();
          break;
      }
    } else {
      // Deposit form
      switch (index) {
        case 4: // Name field
        case 5: // Voucher no field
          if (!_isLoading) _showDepositConfirmation();
          break;
      }
    }
  }

  void _onEscape() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    try {
      final db = await _databaseService.database;

      // Build date filter conditions
      String dateFilter = '';
      List<dynamic> whereArgs = [];

      if (_startDate != null || _endDate != null) {
        dateFilter = ' AND date';
        if (_startDate != null && _endDate != null) {
          dateFilter += ' BETWEEN ? AND ?';
          whereArgs.add(_startDate!.toIso8601String());
          whereArgs.add(_endDate!.toIso8601String());
        } else if (_startDate != null) {
          dateFilter += ' >= ?';
          whereArgs.add(_startDate!.toIso8601String());
        } else if (_endDate != null) {
          dateFilter += ' <= ?';
          whereArgs.add(_endDate!.toIso8601String());
        }
      }

      // Load withdrawal history with date filter
      final withdrawals = await db.rawQuery('''
        SELECT * FROM common_receipt 
        WHERE family_id = 'EXTERNAL' 
        AND event_name IN ('SBI', 'Cooperative')
        $dateFilter
        ORDER BY date DESC
      ''', whereArgs);

      setState(() {
        _withdrawalHistory =
            withdrawals.map((w) => CommonReceipt.fromMap(w)).toList();
      });

      // Load deposit history with date filter
      final deposits = await db.rawQuery('''
        SELECT * FROM expenses 
        WHERE description IN ('SBI', 'Cooperative')
        $dateFilter
        ORDER BY date DESC
      ''', whereArgs);

      setState(() {
        _depositHistory = deposits;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_translate('errorLoadingHistory')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _showInitializationAlert(String bank) async {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            _translate('initializationRequired'),
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(
            _translate('pleaseInitializeBank').replaceAll('{bank}', bank),
            style: GoogleFonts.poppins(),
          ),
          actions: <Widget>[
            TextButton(
              child: Text(
                _translate('goToSettings'),
                style: GoogleFonts.poppins(),
              ),
              onPressed: () {
                // First close the dialog
                Navigator.of(dialogContext).pop();
                // Then navigate to settings screen
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => const SettingsScreen()),
                ).then((_) {
                  // Refresh history when returning from settings
                  _loadHistory();
                });
              },
            ),
            TextButton(
              child: Text(
                _translate('cancel'),
                style: GoogleFonts.poppins(),
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );
  }

  void _clearWithdrawalForm() {
    _withdrawalFormKey.currentState?.reset();
    _payerNameController.clear();
    _amountController.clear();
    _bookNoController.clear();
    _leafNoController.clear();
    _withdrawalChequeNoController.clear();
    _withdrawalDate = DateTime.now();
  }

  void _clearDepositForm() {
    _depositFormKey.currentState?.reset();
    _nameController.clear();
    _voucherNoController.clear();
    _depositAmountController.clear();
    _depositChequeNoController.clear();
    _depositDate = DateTime.now();
  }

  // Helper function to convert number to words
  String _numberToWords(double amount) {
    if (amount == 0) return 'Zero';

    List<String> ones = [
      '',
      'One',
      'Two',
      'Three',
      'Four',
      'Five',
      'Six',
      'Seven',
      'Eight',
      'Nine'
    ];
    List<String> teens = [
      'Ten',
      'Eleven',
      'Twelve',
      'Thirteen',
      'Fourteen',
      'Fifteen',
      'Sixteen',
      'Seventeen',
      'Eighteen',
      'Nineteen'
    ];
    List<String> tens = [
      '',
      '',
      'Twenty',
      'Thirty',
      'Forty',
      'Fifty',
      'Sixty',
      'Seventy',
      'Eighty',
      'Ninety'
    ];

    String convertHundreds(int num) {
      String result = '';
      if (num >= 100) {
        result += ones[num ~/ 100] + ' Hundred ';
        num %= 100;
      }
      if (num >= 20) {
        result += tens[num ~/ 10] + ' ';
        num %= 10;
      } else if (num >= 10) {
        result += teens[num - 10] + ' ';
        return result;
      }
      if (num > 0) {
        result += ones[num] + ' ';
      }
      return result;
    }

    int rupees = amount.toInt();
    int paise = ((amount - rupees) * 100).round();

    String words = '';

    if (rupees >= 10000000) {
      words += convertHundreds(rupees ~/ 10000000) + 'Crore ';
      rupees %= 10000000;
    }
    if (rupees >= 100000) {
      words += convertHundreds(rupees ~/ 100000) + 'Lakh ';
      rupees %= 100000;
    }
    if (rupees >= 1000) {
      words += convertHundreds(rupees ~/ 1000) + 'Thousand ';
      rupees %= 1000;
    }
    if (rupees > 0) {
      words += convertHundreds(rupees);
    }

    words += 'Rupees';

    if (paise > 0) {
      words += ' and ' + convertHundreds(paise) + 'Paise';
    }

    return words.trim() + ' Only';
  }

  Future<void> _showWithdrawalConfirmation() async {
    if (!_withdrawalFormKey.currentState!.validate()) return;

    double amount = double.parse(_amountController.text);
    String amountInWords = _numberToWords(amount);

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            'Confirm Withdrawal',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: Colors.indigo.shade700,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Please confirm the withdrawal details:',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                _buildConfirmationRow('Payer Name:', _payerNameController.text),
                _buildConfirmationRow('Bank:', _selectedBank),
                _buildConfirmationRow('Amount:',
                    '₹${NumberFormat('#,##,###.00').format(amount)}'),
                _buildConfirmationRow('Date:',
                    DateFormat('dd MMM, yyyy').format(_withdrawalDate)),
                _buildConfirmationRow('Book No:', _bookNoController.text),
                _buildConfirmationRow('Leaf No:', _leafNoController.text),
                if (_withdrawalChequeNoController.text.isNotEmpty)
                  _buildConfirmationRow(
                      'Cheque No:', _withdrawalChequeNoController.text),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amount in Words:',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Colors.blue.shade800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        amountInWords,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.blue.shade700,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                _translate('cancel'),
                style: GoogleFonts.poppins(color: Colors.grey.shade600),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo.shade700,
                foregroundColor: Colors.white,
              ),
              child: Text(
                'Confirm & Save',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _executeWithdrawal();
    }
  }

  Widget _buildConfirmationRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w500,
                fontSize: 13,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Colors.grey.shade900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showDepositConfirmation() async {
    if (!_depositFormKey.currentState!.validate()) return;

    double amount = double.parse(_depositAmountController.text);
    String amountInWords = _numberToWords(amount);

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: Text(
            'Confirm Deposit',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: Colors.indigo.shade700,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Please confirm the deposit details:',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                _buildConfirmationRow('Name:', _nameController.text),
                _buildConfirmationRow('Voucher No:', _voucherNoController.text),
                _buildConfirmationRow('Bank:', _selectedDepositBank),
                _buildConfirmationRow('Amount:',
                    '₹${NumberFormat('#,##,###.00').format(amount)}'),
                _buildConfirmationRow(
                    'Date:', DateFormat('dd MMM, yyyy').format(_depositDate)),
                if (_depositChequeNoController.text.isNotEmpty)
                  _buildConfirmationRow(
                      'Cheque No:', _depositChequeNoController.text),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.green.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amount in Words:',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: Colors.green.shade800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        amountInWords,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.green.shade700,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                _translate('cancel'),
                style: GoogleFonts.poppins(color: Colors.grey.shade600),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo.shade700,
                foregroundColor: Colors.white,
              ),
              child: Text(
                'Confirm & Save',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _executeDeposit();
    }
  }

  Future<void> _executeWithdrawal() async {
    setState(() => _isLoading = true);
    bool isSuccess = false;

    try {
      // Check if bank data exists
      final isEmpty = await _databaseService.isBankMonthlyEmpty(_selectedBank);
      if (isEmpty) {
        setState(() => _isLoading = false);
        await _showInitializationAlert(_selectedBank);
        return;
      }

      final db = await _databaseService.database;

      // First, disable foreign key constraints temporarily
      await db.execute('PRAGMA foreign_keys = OFF');

      try {
        // Validate required fields
        if (_payerNameController.text.isEmpty) {
          throw Exception('Payer name is required');
        }

        // Insert the withdrawal directly with raw SQL
        final result = await db.rawInsert(
          '''INSERT INTO common_receipt
             (family_id, payer_name, event_name, amount, date, book_no, leaf_no, payment_mode, cheque_no)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)''',
          [
            'EXTERNAL',
            _payerNameController.text.trim(),
            _selectedBank,
            double.parse(_amountController.text),
            _withdrawalDate.toIso8601String(),
            _bookNoController.text.trim(),
            _leafNoController.text.trim(),
            'Cash',
            _withdrawalChequeNoController.text.trim().isEmpty
                ? null
                : _withdrawalChequeNoController.text.trim(),
          ],
        );

        // If we reach here, the insert was successful
        if (result > 0) {
          isSuccess = true;

          // Update bank monthly data
          await _databaseService.updateBankMonthlyData(
            _withdrawalDate,
            double.parse(_amountController.text),
            false,
            _selectedBank,
          );

          // Clear the form
          _clearWithdrawalForm();

          // Refresh the history
          await _loadHistory();
        } else {
          throw Exception('Failed to save withdrawal');
        }
      } finally {
        // Re-enable foreign key constraints
        await db.execute('PRAGMA foreign_keys = ON');
      }
    } catch (e) {
      // Only show error if the operation wasn't successful
      if (mounted && !isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('${_translate('errorSavingWithdrawal')}: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted && isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_translate('withdrawalSaved')),
            backgroundColor: Colors.green,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _executeDeposit() async {
    if (!_depositFormKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    bool isSuccess = false;

    try {
      // Check if bank data exists
      final isEmpty =
          await _databaseService.isBankMonthlyEmpty(_selectedDepositBank);
      if (isEmpty) {
        setState(() => _isLoading = false);
        await _showInitializationAlert(_selectedDepositBank);
        return;
      }

      final db = await _databaseService.database;

      // Insert the deposit directly using raw SQL
      final result = await db.rawInsert(
        '''INSERT INTO expenses
           (name, voucher_no, description, amount, date, cheque_no)
           VALUES (?, ?, ?, ?, ?, ?)''',
        [
          _nameController.text,
          _voucherNoController.text,
          _selectedDepositBank,
          double.parse(_depositAmountController.text),
          _depositDate.toIso8601String(),
          _depositChequeNoController.text.trim().isEmpty
              ? null
              : _depositChequeNoController.text.trim(),
        ],
      );

      // If we reach here, the insert was successful
      if (result > 0) {
        isSuccess = true;

        // Update bank monthly data
        await _databaseService.updateBankMonthlyData(
          _depositDate,
          double.parse(_depositAmountController.text),
          true,
          _selectedDepositBank,
        );

        // Clear form
        _clearDepositForm();

        // Refresh history
        await _loadHistory();
      } else {
        throw Exception('Failed to save deposit');
      }
    } catch (e) {
      // Only show error if the operation wasn't successful
      if (mounted && !isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_translate('errorSavingDeposit')}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted && isSuccess) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_translate('depositSaved')),
            backgroundColor: Colors.green,
          ),
        );
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.indigo.shade700;

    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text(
              _translate('bankManagement'),
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
              ),
            ),
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
            elevation: 0,
            actions: [
              // Language toggle button
              IconButton(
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
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: _translate('refreshHistory'),
                onPressed: _loadHistory,
              ),
              IconButton(
                icon: const Icon(Icons.home),
                tooltip: _translate('goToDashboard'),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
          body: _keyboardHelper.wrapWithKeyboardListener(
            onButtonActivated: _onButtonActivated,
            onTextFieldActivated: _onTextFieldActivated,
            onEscape: _onEscape,
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(color: primaryColor),
                        const SizedBox(height: 16),
                        Text(
                          _translate('loading'),
                          style: GoogleFonts.poppins(
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  )
                : Row(
                    children: [
                      // Left side - Forms
                      Expanded(
                        flex: 1,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 10,
                                offset: const Offset(2, 0),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              // Tab selector
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _buildTabButton(
                                        _translate('withdrawal'),
                                        0,
                                        primaryColor,
                                      ),
                                    ),
                                    Expanded(
                                      child: _buildTabButton(
                                        _translate('deposit'),
                                        1,
                                        primaryColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Form content
                              Expanded(
                                child: SingleChildScrollView(
                                  child: _selectedTab == 0
                                      ? _buildWithdrawalForm(primaryColor)
                                      : _buildDepositForm(primaryColor),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Right side - History
                      Expanded(
                        flex: 1,
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          color: Colors.grey.shade50,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedTab == 0
                                    ? _translate('withdrawalHistory')
                                    : _translate('depositHistory'),
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Expanded(
                                child: _selectedTab == 0
                                    ? _buildWithdrawalHistory(primaryColor)
                                    : _buildDepositHistory(primaryColor),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildTabButton(String title, int index, Color primaryColor) {
    final isSelected = _selectedTab == index;
    return InkWell(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          _translate(title.toLowerCase()),
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            color: isSelected ? Colors.white : Colors.grey.shade700,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildWithdrawalForm(Color primaryColor) {
    return Form(
      key: _withdrawalFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _translate('newWithdrawal'),
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 20),

          // Payer Name
          Focus(
            focusNode: _keyboardHelper.getTextFieldFocusNode(0),
            child: Builder(
              builder: (context) {
                final isFocused = Focus.of(context).hasFocus;
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: isFocused
                        ? Border.all(color: Colors.blue.shade500, width: 2)
                        : null,
                  ),
                  child: TextFormField(
                    controller: _payerNameController,
                    decoration: InputDecoration(
                      labelText: _translate('payerName'),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: Icon(Icons.person, color: primaryColor),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return _translate('enterPayerName');
                      }
                      return null;
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Bank Selection
          DropdownButtonFormField<String>(
            value: _selectedBank,
            decoration: InputDecoration(
              labelText: _translate('bank'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.account_balance, color: primaryColor),
            ),
            items: ['SBI', 'Cooperative'].map((bank) {
              return DropdownMenuItem(
                value: bank,
                child: Text(bank),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedBank = value);
              }
            },
          ),
          const SizedBox(height: 16),

          // Amount
          TextFormField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: _translate('amount'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.currency_rupee, color: primaryColor),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return _translate('enterAmount');
              }
              if (double.tryParse(value) == null) {
                return _translate('invalidNumber');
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
                initialDate: _withdrawalDate,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) {
                setState(() => _withdrawalDate = picked);
              }
            },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: _translate('date'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: Icon(Icons.calendar_today, color: primaryColor),
              ),
              child: Text(
                DateFormat('dd MMM, yyyy').format(_withdrawalDate),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Book No
          TextFormField(
            controller: _bookNoController,
            decoration: InputDecoration(
              labelText: _translate('bookNo'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.book, color: primaryColor),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return _translate('enterBookNo');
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.bookmark, color: primaryColor),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return _translate('enterLeafNo');
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Cheque No (optional)
          TextFormField(
            controller: _withdrawalChequeNoController,
            decoration: InputDecoration(
              labelText: 'Cheque No (if any)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.receipt_long, color: primaryColor),
              hintText: 'Optional',
            ),
            // No validator since it's optional
          ),
          const SizedBox(height: 24),

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _showWithdrawalConfirmation,
              icon: const Icon(Icons.save),
              label: Text(
                _translate('saveWithdrawal'),
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDepositForm(Color primaryColor) {
    return Form(
      key: _depositFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _translate('newDeposit'),
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 20),

          // Name
          TextFormField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: _translate('name'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.person, color: primaryColor),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return _translate('enterName');
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Voucher No
          TextFormField(
            controller: _voucherNoController,
            decoration: InputDecoration(
              labelText: _translate('voucherNo'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.receipt, color: primaryColor),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return _translate('enterVoucherNo');
              }
              return null;
            },
          ),
          const SizedBox(height: 16),

          // Bank Selection
          DropdownButtonFormField<String>(
            value: _selectedDepositBank,
            decoration: InputDecoration(
              labelText: _translate('bank'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.account_balance, color: primaryColor),
            ),
            items: ['SBI', 'Cooperative'].map((bank) {
              return DropdownMenuItem(
                value: bank,
                child: Text(bank),
              );
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedDepositBank = value);
              }
            },
          ),
          const SizedBox(height: 16),

          // Amount
          TextFormField(
            controller: _depositAmountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: _translate('amount'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.currency_rupee, color: primaryColor),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return _translate('enterAmount');
              }
              if (double.tryParse(value) == null) {
                return _translate('invalidNumber');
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
                initialDate: _depositDate,
                firstDate: DateTime(2000),
                lastDate: DateTime(2100),
              );
              if (picked != null) {
                setState(() => _depositDate = picked);
              }
            },
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: _translate('date'),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                prefixIcon: Icon(Icons.calendar_today, color: primaryColor),
              ),
              child: Text(
                DateFormat('dd MMM, yyyy').format(_depositDate),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Cheque No (optional)
          TextFormField(
            controller: _depositChequeNoController,
            decoration: InputDecoration(
              labelText: 'Cheque No (if any)',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              prefixIcon: Icon(Icons.receipt_long, color: primaryColor),
              hintText: 'Optional',
            ),
            // No validator since it's optional
          ),
          const SizedBox(height: 24),

          // Submit Button
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _showDepositConfirmation,
              icon: const Icon(Icons.save),
              label: Text(
                _translate('saveDeposit'),
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWithdrawalHistory(Color primaryColor) {
    return Column(
      children: [
        // Date filter section
        Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _startDate ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() {
                        _startDate = date;
                      });
                      _loadHistory();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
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
                              : DateFormat('dd/MM/yyyy').format(_startDate!),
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
                    );
                    if (date != null) {
                      setState(() {
                        _endDate = date;
                      });
                      _loadHistory();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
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
                              : DateFormat('dd/MM/yyyy').format(_endDate!),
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
                    _loadHistory();
                  },
                  tooltip: _translate('clearFilter'),
                ),
            ],
          ),
        ),
        // History list
        Expanded(
          child: _withdrawalHistory.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _translate('noWithdrawalHistory'),
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _withdrawalHistory.length,
                  itemBuilder: (context, index) {
                    final withdrawal = _withdrawalHistory[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.account_balance,
                            color: primaryColor,
                          ),
                        ),
                        title: Text(
                          withdrawal.payerName ?? _translate('unknown'),
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              '${_translate('bank')}: ${withdrawal.eventName}',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              '${_translate('date')}: ${DateFormat('dd MMM, yyyy').format(withdrawal.date)}',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              '${_translate('bookNo')}: ${withdrawal.bookNo}, ${_translate('leafNo')}: ${withdrawal.leafNo}',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            if (withdrawal.chequeNo != null &&
                                withdrawal.chequeNo!.isNotEmpty)
                              Text(
                                'Cheque No: ${withdrawal.chequeNo}',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                        trailing: Text(
                          NumberFormat.currency(symbol: '₹', decimalDigits: 2)
                              .format(withdrawal.amount),
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDepositHistory(Color primaryColor) {
    return Column(
      children: [
        // Date filter section
        Padding(
          padding: const EdgeInsets.only(bottom: 16.0),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: _startDate ?? DateTime.now(),
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) {
                      setState(() {
                        _startDate = date;
                      });
                      _loadHistory();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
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
                              : DateFormat('dd/MM/yyyy').format(_startDate!),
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
                    );
                    if (date != null) {
                      setState(() {
                        _endDate = date;
                      });
                      _loadHistory();
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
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
                              : DateFormat('dd/MM/yyyy').format(_endDate!),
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
                    _loadHistory();
                  },
                  tooltip: _translate('clearFilter'),
                ),
            ],
          ),
        ),
        // History list
        Expanded(
          child: _depositHistory.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.history,
                        size: 64,
                        color: Colors.grey.shade400,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _translate('noDepositHistory'),
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: _depositHistory.length,
                  itemBuilder: (context, index) {
                    final deposit = _depositHistory[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.account_balance,
                            color: primaryColor,
                          ),
                        ),
                        title: Text(
                          deposit['name'] as String,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              '${_translate('bank')}: ${deposit['description']}',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              '${_translate('date')}: ${DateFormat('dd MMM, yyyy').format(DateTime.parse(deposit['date']))}',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            Text(
                              '${_translate('voucherNo')}: ${deposit['voucher_no']}',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            if (deposit['cheque_no'] != null &&
                                deposit['cheque_no'].toString().isNotEmpty)
                              Text(
                                'Cheque No: ${deposit['cheque_no']}',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                          ],
                        ),
                        trailing: Text(
                          NumberFormat.currency(symbol: '₹', decimalDigits: 2)
                              .format(deposit['amount']),
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
