import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/log_service.dart';
import 'dart:developer' as developer;
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import 'package:flutter/foundation.dart';

class VoucherScreen extends StatefulWidget {
  const VoucherScreen({super.key});

  @override
  State<VoucherScreen> createState() => _VoucherScreenState();
}

class _VoucherScreenState extends State<VoucherScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _databaseService = DatabaseService();
  final LogService _logService = LogService();
  bool _isLoading = false;
  List<Expense> _vouchers = [];
  DateTime? _startDate;
  DateTime? _endDate;

  // Edit mode variables
  bool _isEditMode = false;
  Expense? _editingVoucher;

  // Translations map
  final Map<String, Map<String, String>> _translations = {
    'en': {
      'voucherManagement': 'Voucher Management',
      'refresh': 'Refresh',
      'goToDashboard': 'Go to Dashboard',
      'voucherDetails': 'Voucher Details',
      'name': 'Name',
      'enterName': 'Please enter a name',
      'voucherNo': 'Voucher No',
      'enterVoucherNo': 'Please enter voucher no',
      'description': 'Description',
      'selectDescription': 'Select description',
      'customDescription': 'Custom Description',
      'enterDescription': 'Please enter a description',
      'amount': 'Amount',
      'enterAmount': 'Please enter amount',
      'invalidNumber': 'Please enter a valid number',
      'amountGreaterThanZero': 'Amount must be greater than zero',
      'date': 'Date',
      'saveVoucher': 'Save Voucher',
      'previousVouchers': 'Previous Vouchers',
      'fromDate': 'From Date',
      'toDate': 'To Date',
      'clearFilter': 'Clear filter',
      'noVouchersFound': 'No vouchers found',
      'close': 'Close',
      'edit': 'Edit',
      'delete': 'Delete',
      'confirmDelete': 'Confirm Delete',
      'deleteConfirmMessage': 'Are you sure you want to delete this voucher?',
      'cancel': 'Cancel',
      'updateVoucher': 'Update Voucher',
      'voucherUpdated': 'Voucher updated successfully',
      'voucherDeleted': 'Voucher deleted successfully',
      'editMode': 'Edit Mode'
    },
    'ml': {
      'voucherManagement': 'വൗച്ചർ മാനേജ്മെന്റ്',
      'refresh': 'പുതുക്കുക',
      'goToDashboard': 'ഡാഷ്ബോർഡിലേക്ക് പോകുക',
      'voucherDetails': 'വൗച്ചർ വിശദാംശങ്ങൾ',
      'name': 'പേര്',
      'enterName': 'പേര് നൽകുക',
      'voucherNo': 'വൗച്ചർ നമ്പർ',
      'enterVoucherNo': 'വൗച്ചർ നമ്പർ നൽകുക',
      'description': 'വിവരണം',
      'selectDescription': 'വിവരണം തിരഞ്ഞെടുക്കുക',
      'customDescription': 'കസ്റ്റം വിവരണം',
      'enterDescription': 'വിവരണം നൽകുക',
      'amount': 'തുക',
      'enterAmount': 'തുക നൽകുക',
      'invalidNumber': 'സാധുവായ നമ്പർ നൽകുക',
      'amountGreaterThanZero': 'തുക പൂജ്യത്തേക്കാൾ കൂടുതലായിരിക്കണം',
      'date': 'തീയതി',
      'saveVoucher': 'വൗച്ചർ സേവ് ചെയ്യുക',
      'previousVouchers': 'മുൻ വൗച്ചറുകൾ',
      'fromDate': 'തീയതി മുതൽ',
      'toDate': 'തീയതി വരെ',
      'clearFilter': 'ഫിൽട്ടർ മായ്ക്കുക',
      'noVouchersFound': 'വൗച്ചറുകളൊന്നും കണ്ടെത്തിയില്ല',
      'close': 'അടയ്ക്കുക',
      'edit': 'എഡിറ്റ്',
      'delete': 'ഡിലീറ്റ്',
      'confirmDelete': 'ഡിലീറ്റ് സ്ഥിരീകരിക്കുക',
      'deleteConfirmMessage': 'ഈ വൗച്ചർ ഡിലീറ്റ് ചെയ്യണമെന്ന് ഉറപ്പാണോ?',
      'cancel': 'റദ്ദാക്കുക',
      'updateVoucher': 'വൗച്ചർ അപ്ഡേറ്റ് ചെയ്യുക',
      'voucherUpdated': 'വൗച്ചർ വിജയകരമായി അപ്ഡേറ്റ് ചെയ്തു',
      'voucherDeleted': 'വൗച്ചർ വിജയകരമായി ഡിലീറ്റ് ചെയ്തു',
      'editMode': 'എഡിറ്റ് മോഡ്'
    }
  };

  // Helper function to get translations
  String _translate(String key) {
    return _translations[
            context.read<LanguageProvider>().isEnglish ? 'en' : 'ml']?[key] ??
        key;
  }

  // Form controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _voucherNoController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  // Predefined descriptions
  final List<String> _predefinedDescriptions = [
    'അംഗത്വഫീസ്',
    'അംഗത്വ സംഭാവന',
    'P & SE ഫണ്ട്‌',
    'യൂണിയൻ പൊതുഫണ്ട്',
    'വിവാഹ സംഭാവന',
    'വിദ്യാഭ്യാസ ഫണ്ട്',
    'വിവാഹ സ്പെഷ്യൽ സംഭാവന',
    'യൂണിയൻ ഫീസ്',
    'ദുരിതാശ്വാസ നിധി',
    'യോഗനാദം വരിസംഖ്യ',
    'യാത്ര',
    'ദേവസ്വം & മണ്ഡലവ്രതം',
    'സാമൂഹ്യക്ഷേമ സഹായം'
        'മെയിന്റനൻസ്',
    'ശാന്തി ശമ്പളം',
    'സ്വീപ്പർ ശമ്പളം',
    'ശുചീകരണം',
    'സ്റ്റേഷനറി & തപാൽ',
    'അച്ചടി',
    'ഗുരുദേവ ജയന്തി',
    'മഹാസമാധി',
    'മരണാനന്തര സഹായം',
    'ഫോൺ ചാർജ്',
    'കോളേജ് കെട്ടിടഫണ്ട്',
    'ഉത്സവം',
    'ബാങ്ക് നിക്ഷേപം',
    'ശിവഗിരി തീർത്ഥാടനം',
    'പെയിന്റിംഗ്',
    'പലവക',
    'കടം തിരികെ',
    'സ്വീകരണം',
    'കറന്റ് ചാർജ്',
    'റിക്കാർഡുകൾ',
    'Other'
  ];

  // Flag for custom description
  bool _isCustomDescription = false;

  @override
  void initState() {
    super.initState();
    _loadVouchers();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _voucherNoController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadVouchers() async {
    setState(() => _isLoading = true);
    try {
      final db = await _databaseService.database;
      final List<Map<String, dynamic>> maps = await db.query(
        'expenses',
        orderBy: 'date DESC',
      );
      setState(() {
        _vouchers = List.generate(maps.length, (i) => Expense.fromMap(maps[i]));
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode)
        developer.log('Error loading vouchers: $e', name: 'VoucherScreen');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveVoucher() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      if (_isEditMode && _editingVoucher != null) {
        // Log the update with before and after details
        await _logService.log(
          'VOUCHER UPDATED - ID: ${_editingVoucher!.expenseId}\n'
          'BEFORE: Name: ${_editingVoucher!.name}, Voucher No: ${_editingVoucher!.voucherNo}, Description: ${_editingVoucher!.description}, Amount: ₹${_editingVoucher!.amount.toStringAsFixed(2)}\n'
          'AFTER: Name: ${_nameController.text}, Voucher No: ${_voucherNoController.text}, Description: ${_descriptionController.text}, Amount: ₹${double.parse(_amountController.text).toStringAsFixed(2)}',
          name: 'Voucher Management',
        );

        // Update existing voucher
        final updatedExpense = Expense(
          expenseId: _editingVoucher!.expenseId,
          name: _nameController.text,
          voucherNo: _voucherNoController.text,
          description: _descriptionController.text,
          amount: double.parse(_amountController.text),
          date: _selectedDate,
        );

        developer.log('Updating voucher: ${updatedExpense.toMap()}',
            name: 'VoucherScreen');

        await _databaseService.updateExpense(updatedExpense);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_translate('voucherUpdated')),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Insert new voucher
        final expense = Expense(
          name: _nameController.text,
          voucherNo: _voucherNoController.text,
          description: _descriptionController.text,
          amount: double.parse(_amountController.text),
          date: _selectedDate,
        );

        developer.log('Saving voucher: ${expense.toMap()}',
            name: 'VoucherScreen');

        await _databaseService.insertExpense(expense);

        // Log the new voucher creation
        await _logService.log(
          'NEW VOUCHER CREATED - Name: ${_nameController.text}, Voucher No: ${_voucherNoController.text}, Description: ${_descriptionController.text}, Amount: ₹${double.parse(_amountController.text).toStringAsFixed(2)}',
          name: 'Voucher Management',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Voucher saved successfully'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }

      // Reload vouchers list
      await _loadVouchers();
    } catch (e, stackTrace) {
      developer.log('Error saving voucher',
          name: 'VoucherScreen', error: e, stackTrace: stackTrace);
      if (kDebugMode)
        developer.log('ERROR: Failed to save voucher: $e',
            name: 'VoucherScreen');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace', name: 'VoucherScreen');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    // Clear form after successful save
    _clearForm();
  }

  void _clearForm() {
    _nameController.clear();
    _voucherNoController.clear();
    _descriptionController.clear();
    _amountController.clear();
    setState(() {
      _selectedDate = DateTime.now();
      _isCustomDescription = false;
      _isEditMode = false;
      _editingVoucher = null;
    });
  }

  void _editVoucher(Expense voucher) {
    setState(() {
      _isEditMode = true;
      _editingVoucher = voucher;
      _nameController.text = voucher.name;
      _voucherNoController.text = voucher.voucherNo;
      _descriptionController.text = voucher.description;
      _amountController.text = voucher.amount.toString();
      _selectedDate = voucher.date;
      _isCustomDescription =
          !_predefinedDescriptions.contains(voucher.description);
    });
    Navigator.pop(context); // Close the details dialog
  }

  Future<void> _deleteVoucher(Expense voucher) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_translate('confirmDelete')),
        content: Text(_translate('deleteConfirmMessage')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_translate('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Text(_translate('delete')),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        // Log the deletion before actually deleting
        await _logService.log(
          'VOUCHER DELETED - ID: ${voucher.expenseId}, Name: ${voucher.name}, Voucher No: ${voucher.voucherNo}, Description: ${voucher.description}, Amount: ₹${voucher.amount.toStringAsFixed(2)}',
          name: 'Voucher Management',
        );

        await _databaseService.deleteExpense(voucher.expenseId!);
        await _loadVouchers();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_translate('voucherDeleted')),
              backgroundColor: Colors.green,
            ),
          );
        }
        Navigator.pop(context); // Close the details dialog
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

  void _showVoucherDetails(Expense voucher) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Voucher Details',
            style: TextStyle(color: Colors.teal.shade700)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildDetailRow('Name:', voucher.name),
              _buildDetailRow('Voucher No:', voucher.voucherNo),
              _buildDetailRow('Description:', voucher.description),
              _buildDetailRow(
                  'Amount:', '₹${voucher.amount.toStringAsFixed(2)}'),
              _buildDetailRow(
                  'Date:', DateFormat('dd/MM/yyyy').format(voucher.date)),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => _editVoucher(voucher),
            style: TextButton.styleFrom(foregroundColor: Colors.blue),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.edit, size: 16),
                const SizedBox(width: 4),
                Text(_translate('edit')),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _deleteVoucher(voucher),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.delete, size: 16),
                const SizedBox(width: 4),
                Text(_translate('delete')),
              ],
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(_translate('close')),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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

  List<Expense> get _filteredVouchers {
    return _vouchers.where((voucher) {
      // First, exclude vouchers with SBI or Co-operative in description
      final description = voucher.description.toLowerCase();
      if (description.contains('sbi') ||
          description.contains('co-operative') ||
          description.contains('cooperative') ||
          description.contains('bank')) {
        return false;
      }

      // Then apply date filtering if dates are set
      if (_startDate == null && _endDate == null) {
        return true;
      }

      final voucherDate = DateTime(
        voucher.date.year,
        voucher.date.month,
        voucher.date.day,
      );

      if (_startDate != null && _endDate != null) {
        final start = DateTime(
          _startDate!.year,
          _startDate!.month,
          _startDate!.day,
        );
        final end = DateTime(
          _endDate!.year,
          _endDate!.month,
          _endDate!.day,
        );
        return voucherDate.isAfter(start.subtract(const Duration(days: 1))) &&
            voucherDate.isBefore(end.add(const Duration(days: 1)));
      } else if (_startDate != null) {
        final start = DateTime(
          _startDate!.year,
          _startDate!.month,
          _startDate!.day,
        );
        return voucherDate.isAfter(start.subtract(const Duration(days: 1)));
      } else if (_endDate != null) {
        final end = DateTime(
          _endDate!.year,
          _endDate!.month,
          _endDate!.day,
        );
        return voucherDate.isBefore(end.add(const Duration(days: 1)));
      }
      return true;
    }).toList();
  }

  void _clearDateFilter() {
    setState(() {
      _startDate = null;
      _endDate = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<LanguageProvider>(
      builder: (context, languageProvider, child) {
        return Scaffold(
          appBar: AppBar(
            title: Text(_translate('voucherManagement'),
                style: TextStyle(color: Colors.white)),
            backgroundColor: Colors.teal,
            foregroundColor: Colors.white,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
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
                tooltip: _translate('refresh'),
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                  });
                  _loadVouchers();
                },
              ),
              IconButton(
                icon: const Icon(Icons.home),
                tooltip: _translate('goToDashboard'),
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
              ),
            ],
          ),
          body: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Row(
                  children: [
                    // Left side - Voucher Form
                    Expanded(
                      flex: 1,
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            _translate('voucherDetails'),
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.teal.shade800,
                                            ),
                                          ),
                                          if (_isEditMode) ...[
                                            const SizedBox(width: 8),
                                            Chip(
                                              label: Text(
                                                _translate('editMode'),
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              backgroundColor: Colors.orange,
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 16),

                                      // Name Field (previously Voucher No)
                                      TextFormField(
                                        controller: _nameController,
                                        decoration: InputDecoration(
                                          labelText: _translate('name'),
                                          prefixIcon: const Icon(Icons.person,
                                              color: Colors.brown),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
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
                                          prefixIcon: const Icon(Icons.numbers,
                                              color: Colors.blue),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return _translate('enterVoucherNo');
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 16),

                                      // Description
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _translate('description'),
                                            style: TextStyle(
                                              fontSize: 16,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: DropdownButtonFormField<
                                                    String>(
                                                  decoration: InputDecoration(
                                                    hintText: _translate(
                                                        'selectDescription'),
                                                    prefixIcon: const Icon(
                                                        Icons.description,
                                                        color: Colors.purple),
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              10),
                                                    ),
                                                  ),
                                                  isExpanded: true,
                                                  value: _isCustomDescription
                                                      ? null
                                                      : _descriptionController
                                                              .text.isEmpty
                                                          ? null
                                                          : _descriptionController
                                                              .text,
                                                  items: _predefinedDescriptions
                                                      .map((String value) {
                                                    return DropdownMenuItem<
                                                        String>(
                                                      value: value,
                                                      child: Text(value),
                                                    );
                                                  }).toList(),
                                                  onChanged:
                                                      (String? newValue) {
                                                    setState(() {
                                                      if (newValue == 'Other') {
                                                        _isCustomDescription =
                                                            true;
                                                        _descriptionController
                                                            .clear();
                                                      } else {
                                                        _isCustomDescription =
                                                            false;
                                                        _descriptionController
                                                                .text =
                                                            newValue ?? '';
                                                      }
                                                    });
                                                  },
                                                  validator: (value) {
                                                    if (!_isCustomDescription &&
                                                        (value == null ||
                                                            value.isEmpty)) {
                                                      return 'Please select a description';
                                                    }
                                                    return null;
                                                  },
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (_isCustomDescription) ...[
                                            const SizedBox(height: 16),
                                            TextFormField(
                                              controller:
                                                  _descriptionController,
                                              decoration: InputDecoration(
                                                labelText: _translate(
                                                    'customDescription'),
                                                prefixIcon: const Icon(
                                                    Icons.edit,
                                                    color: Colors.orange),
                                                border: OutlineInputBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                              ),
                                              validator: (value) {
                                                if (_isCustomDescription &&
                                                    (value == null ||
                                                        value.isEmpty)) {
                                                  return _translate(
                                                      'enterDescription');
                                                }
                                                return null;
                                              },
                                            ),
                                          ],
                                        ],
                                      ),
                                      const SizedBox(height: 16),

                                      // Amount
                                      TextFormField(
                                        controller: _amountController,
                                        decoration: InputDecoration(
                                          labelText: _translate('amount'),
                                          prefixIcon: const Icon(
                                              Icons.attach_money,
                                              color: Colors.green),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                        keyboardType: TextInputType.number,
                                        validator: (value) {
                                          if (value == null || value.isEmpty) {
                                            return _translate('enterAmount');
                                          }
                                          if (double.tryParse(value) == null) {
                                            return _translate('invalidNumber');
                                          }
                                          if (double.parse(value) <= 0) {
                                            return _translate(
                                                'amountGreaterThanZero');
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 16),

                                      // Date Picker
                                      InkWell(
                                        onTap: () async {
                                          final date = await showDatePicker(
                                            context: context,
                                            initialDate: _selectedDate,
                                            firstDate: DateTime(2000),
                                            lastDate: DateTime.now(),
                                            builder: (context, child) {
                                              return Theme(
                                                data:
                                                    Theme.of(context).copyWith(
                                                  colorScheme:
                                                      const ColorScheme.light(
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
                                              _selectedDate = date;
                                            });
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            border: Border.all(
                                                color: Colors.grey.shade400),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.calendar_today,
                                                  color: Colors.teal),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      _translate('date'),
                                                      style: const TextStyle(
                                                        color: Colors.grey,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      DateFormat('dd/MM/yyyy')
                                                          .format(
                                                              _selectedDate),
                                                      style: const TextStyle(
                                                          fontSize: 16),
                                                    ),
                                                  ],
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
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      icon: Icon(_isEditMode
                                          ? Icons.update
                                          : Icons.save),
                                      label: Text(
                                        _translate(_isEditMode
                                            ? 'updateVoucher'
                                            : 'saveVoucher'),
                                        style: const TextStyle(fontSize: 16),
                                      ),
                                      onPressed: _saveVoucher,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _isEditMode
                                            ? Colors.orange
                                            : Colors.teal,
                                        foregroundColor: Colors.white,
                                        minimumSize:
                                            const Size(double.infinity, 48),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_isEditMode) ...[
                                    const SizedBox(width: 12),
                                    ElevatedButton(
                                      onPressed: _clearForm,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.grey,
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size(100, 48),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      ),
                                      child: Text(_translate('cancel')),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // Right side - Vouchers List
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _translate('previousVouchers'),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.teal.shade800,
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
                                            initialDate:
                                                _startDate ?? DateTime.now(),
                                            firstDate: DateTime(2000),
                                            lastDate: DateTime.now(),
                                            builder: (context, child) {
                                              return Theme(
                                                data:
                                                    Theme.of(context).copyWith(
                                                  colorScheme:
                                                      const ColorScheme.light(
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
                                            border: Border.all(
                                                color: Colors.grey.shade300),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(Icons.calendar_today,
                                                  size: 16,
                                                  color: Colors.teal.shade700),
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
                                            initialDate:
                                                _endDate ?? DateTime.now(),
                                            firstDate: DateTime(2000),
                                            lastDate: DateTime.now(),
                                            builder: (context, child) {
                                              return Theme(
                                                data:
                                                    Theme.of(context).copyWith(
                                                  colorScheme:
                                                      const ColorScheme.light(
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
                                            border: Border.all(
                                                color: Colors.grey.shade300),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(Icons.calendar_today,
                                                  size: 16,
                                                  color: Colors.teal.shade700),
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
                                        onPressed: _clearDateFilter,
                                        tooltip: _translate('clearFilter'),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: _vouchers.isEmpty
                                ? Center(
                                    child: Text(
                                      _translate('noVouchersFound'),
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                        fontSize: 16,
                                      ),
                                    ),
                                  )
                                : ListView.builder(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    itemCount: _filteredVouchers.length,
                                    itemBuilder: (context, index) {
                                      final voucher = _filteredVouchers[index];
                                      return Card(
                                        margin:
                                            const EdgeInsets.only(bottom: 8),
                                        child: ListTile(
                                          leading: CircleAvatar(
                                            backgroundColor:
                                                Colors.teal.shade100,
                                            child: const Icon(Icons.receipt,
                                                color: Colors.teal),
                                          ),
                                          title: Text(
                                            voucher.description,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold),
                                          ),
                                          subtitle: Text(
                                            '₹${voucher.amount.toStringAsFixed(2)} • ${DateFormat('dd/MM/yyyy').format(voucher.date)}',
                                          ),
                                          trailing: const Icon(
                                              Icons.arrow_forward_ios,
                                              size: 16),
                                          onTap: () =>
                                              _showVoucherDetails(voucher),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}
