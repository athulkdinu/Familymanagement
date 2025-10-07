import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/family.dart';
import '../services/database_service.dart';
import '../utils/keyboard_navigation_helper.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class EditFamilyScreen extends StatefulWidget {
  final Family family;

  const EditFamilyScreen({
    super.key,
    required this.family,
  });

  @override
  State<EditFamilyScreen> createState() => _EditFamilyScreenState();
}

class _EditFamilyScreenState extends State<EditFamilyScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _databaseService = DatabaseService();
  final _keyboardHelper = KeyboardNavigationHelper();
  bool _isLoading = false;
  bool _isEnglish = true; // Language toggle state

  // Translations map made static const for better performance
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'addNewFamily': 'Add New Family',
      'editFamily': 'Edit Family',
      'goToDashboard': 'Go to Dashboard',
      'familyInformation': 'Family Information',
      'familyId': 'Family ID',
      'enterFamilyId': 'Please enter family ID',
      'headName': 'Head Name',
      'enterHeadName': 'Please enter head name',
      'contact': 'Contact',
      'address': 'Address',
      'job': 'Job',
      'education': 'Education',
      'gender': 'Gender',
      'bloodGroup': 'Blood Group',
      'unit': 'Unit',
      'debtAmount': 'Debt Amount',
      'enterDebtAmount': 'Please enter debt amount',
      'enterValidNumber': 'Please enter a valid number',
      'dateOfBirth': 'Date of Birth',
      'notSelected': 'Not selected',
      'saveChanges': 'Save Changes',
      'familyUpdated': 'Family updated successfully',
      'errorUpdating': 'Error updating family data',
      'male': 'Male',
      'female': 'Female',
      'other': 'Other'
    },
    'ml': {
      'addNewFamily': 'പുതിയ കുടുംബം ചേർക്കുക',
      'editFamily': 'കുടുംബ വിവരങ്ങൾ എഡിറ്റ് ചെയ്യുക',
      'goToDashboard': 'ഡാഷ്ബോർഡിലേക്ക് പോകുക',
      'familyInformation': 'കുടുംബ വിവരങ്ങൾ',
      'familyId': 'കുടുംബ ഐഡി',
      'enterFamilyId': 'കുടുംബ ഐഡി നൽകുക',
      'headName': 'കുടുംബനാഥന്റെ പേര്',
      'enterHeadName': 'കുടുംബനാഥന്റെ പേര് നൽകുക',
      'contact': 'കോൺടാക്റ്റ്',
      'address': 'വിലാസം',
      'job': 'ജോലി',
      'education': 'വിദ്യാഭ്യാസം',
      'gender': 'ലിംഗം',
      'bloodGroup': 'രക്തഗ്രൂപ്പ്',
      'unit': 'കുടുംബയൂണിറ്റ്',
      'debtAmount': 'കുടിശ്ശിക തുക',
      'enterDebtAmount': 'കുടിശ്ശിക തുക നൽകുക',
      'enterValidNumber': 'സാധുവായ നമ്പർ നൽകുക',
      'dateOfBirth': 'ജനനത്തീയതി',
      'notSelected': 'തിരഞ്ഞെടുത്തിട്ടില്ല',
      'saveChanges': 'മാറ്റങ്ങൾ സേവ് ചെയ്യുക',
      'familyUpdated': 'കുടുംബ വിവരങ്ങൾ വിജയകരമായി അപ്ഡേറ്റ് ചെയ്തു',
      'errorUpdating': 'കുടുംബ വിവരങ്ങൾ അപ്ഡേറ്റ് ചെയ്യുന്നതിൽ പിശക്',
      'male': 'പുരുഷൻ',
      'female': 'സ്ത്രീ',
      'other': 'മറ്റുള്ളവ'
    }
  };

  // Helper function to get translations
  String _translate(String key) {
    return _translations[_isEnglish ? 'en' : 'ml']?[key] ?? key;
  }

  // Family form controllers
  late final TextEditingController _familyIdController;
  late final TextEditingController _headNameController;
  late final TextEditingController _contactController;
  late final TextEditingController _addressController;
  late final TextEditingController _jobController;
  late final TextEditingController _educationController;
  late String _selectedGender;
  late String _selectedBloodGroup;
  late String _selectedUnit;
  DateTime? _selectedDob;
  late final TextEditingController _debtController;

  // Blood group options
  final List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
    'Unknown'
  ];

  // Unit options
  final List<String> _units = [
    'കുമാരനാശാൻ കുടുംബയൂണിറ്റ്',
    'ഗുരുകുലം കുടുംബയൂണിറ്റ്',
    'ടി കെ മാധവൻ കുടുംബയൂണിറ്റ്',
    'ഡോക്ടർ പൽപ്പു കുടുംബയൂണിറ്റ്',
    'വയല്‍വാരം കുടുംബയൂണിറ്റ്'
  ];

  @override
  void initState() {
    super.initState();

    // Initialize keyboard navigation: 6 text fields, 1 button (Save Changes)
    _keyboardHelper.initialize(buttonCount: 1, textFieldCount: 6);

    // Initialize controllers with family data
    _familyIdController = TextEditingController(text: widget.family.familyId);
    _headNameController = TextEditingController(text: widget.family.headName);
    _contactController =
        TextEditingController(text: widget.family.contact ?? '');
    _addressController =
        TextEditingController(text: widget.family.address ?? '');
    _jobController = TextEditingController(text: widget.family.job ?? '');
    _educationController =
        TextEditingController(text: widget.family.education ?? '');
    _selectedGender = widget.family.gender ?? 'Male';
    _selectedBloodGroup = widget.family.bloodGroup ?? 'Unknown';

    // Handle legacy unit values
    String unitValue = widget.family.unit ?? 'കുമാരനാശാൻ കുടുംബയൂണിറ്റ്';
    switch (unitValue) {
      case 'Unit1':
        unitValue = 'കുമാരനാശാൻ കുടുംബയൂണിറ്റ്';
        break;
      case 'Unit2':
        unitValue = 'ഗുരുകുലം കുടുംബയൂണിറ്റ്';
        break;
      case 'Unit3':
        unitValue = 'ടി കെ മാധവൻ കുടുംബയൂണിറ്റ്';
        break;
      case 'Unit4':
        unitValue = 'ഡോക്ടർ പൽപ്പു കുടുംബയൂണിറ്റ്';
        break;
      case 'Unit5':
        unitValue = 'വയല്‍വാരം കുടുംബയൂണിറ്റ്';
        break;
      case 'കുമാരനാശാൻ':
        unitValue = 'കുമാരനാശാൻ കുടുംബയൂണിറ്റ്';
        break;
      case 'ഗുരുകുലം':
        unitValue = 'ഗുരുകുലം കുടുംബയൂണിറ്റ്';
        break;
      case 'ടി കെ മാധവൻ':
        unitValue = 'ടി കെ മാധവൻ കുടുംബയൂണിറ്റ്';
        break;
      case 'ഡോക്ടർ പൽപ്പു':
        unitValue = 'ഡോക്ടർ പൽപ്പു കുടുംബയൂണിറ്റ്';
        break;
      case 'വയല്‍വാരം':
        unitValue = 'വയല്‍വാരം കുടുംബയൂണിറ്റ്';
        break;
    }
    _selectedUnit = unitValue;

    _debtController =
        TextEditingController(text: widget.family.debt.toString());
    _selectedDob = widget.family.dob;
  }

  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Save Changes button
        if (!_isLoading) {
          _saveFamily();
        }
        break;
    }
  }

  void _onTextFieldActivated(int textFieldIndex) {
    // Move to next text field or submit form on last field
    if (textFieldIndex < 5) {
      final nextFocus =
          _keyboardHelper.getTextFieldFocusNode(textFieldIndex + 1);
      nextFocus?.requestFocus();
    } else {
      // Last field - save family
      if (!_isLoading) {
        _saveFamily();
      }
    }
  }

  void _onEscape() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _keyboardHelper.dispose();
    _familyIdController.dispose();
    _headNameController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    _jobController.dispose();
    _educationController.dispose();
    _debtController.dispose();
    super.dispose();
  }

  Future<void> _saveFamily() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      developer.log('Updating family with ID: ${_familyIdController.text}',
          name: 'EditFamilyScreen');

      // Log original values
      developer.log(
          'Original family values - debt: ${widget.family.debt}, initialDebt: ${widget.family.initialDebt}',
          name: 'EditFamilyScreen');

      // Create updated family object
      final updatedFamily = Family(
        familyId: _familyIdController.text,
        headName: _headNameController.text,
        contact:
            _contactController.text.isNotEmpty ? _contactController.text : null,
        address:
            _addressController.text.isNotEmpty ? _addressController.text : null,
        job: _jobController.text.isNotEmpty ? _jobController.text : null,
        education: _educationController.text.isNotEmpty
            ? _educationController.text
            : null,
        bloodGroup:
            _selectedBloodGroup != 'Unknown' ? _selectedBloodGroup : null,
        gender: _selectedGender,
        unit: _selectedUnit,
        debt: widget.family.debt, // Preserve the original debt value
        initialDebt: widget
            .family.initialDebt, // Preserve the original initial_debt value
        dob: _selectedDob,
      );

      // Log updated values
      developer.log(
          'Updated family values - debt: ${updatedFamily.debt}, initialDebt: ${updatedFamily.initialDebt}',
          name: 'EditFamilyScreen');

      // Log family details
      developer.log('Updated family details: ${updatedFamily.toMap()}',
          name: 'EditFamilyScreen');

      // Save family to database
      await _databaseService.updateFamily(updatedFamily);
      developer.log('Family updated successfully', name: 'EditFamilyScreen');

      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_translate('familyUpdated')),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e, stackTrace) {
      // Log error details
      developer.log('Error updating family data',
          name: 'EditFamilyScreen', error: e, stackTrace: stackTrace);
      if (kDebugMode) {
        developer.log('ERROR: Failed to update family data: $e',
            name: 'EditFamilyScreen');
      }

      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_translate('errorUpdating')}: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _translate('editFamily'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          // Language toggle button
          IconButton(
            icon: Text(
              _isEnglish ? 'ML' : 'EN',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            onPressed: () {
              setState(() {
                _isEnglish = !_isEnglish;
              });
            },
            tooltip: _isEnglish ? 'Switch to Malayalam' : 'Switch to English',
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
      body: _keyboardHelper.wrapWithKeyboardListener(
        onButtonActivated: _onButtonActivated,
        onTextFieldActivated: _onTextFieldActivated,
        onEscape: _onEscape,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.blue.withValues(alpha: 0.1), Colors.white],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Form(
                    key: _formKey,
                    child: ListView(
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
                                Row(
                                  children: [
                                    Icon(Icons.family_restroom,
                                        size: 28, color: Colors.blue.shade700),
                                    const SizedBox(width: 10),
                                    Text(
                                      _translate('familyInformation'),
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                TextFormField(
                                  controller: _familyIdController,
                                  decoration: InputDecoration(
                                    labelText: _translate('familyId'),
                                    hintText: 'E.g., FAM001',
                                    prefixIcon: const Icon(Icons.badge,
                                        color: Colors.blue),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                          color: Colors.blue.shade700,
                                          width: 2),
                                    ),
                                  ),
                                  enabled: false,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return _translate('enterFamilyId');
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _headNameController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(0),
                                  decoration: InputDecoration(
                                    labelText: _translate('headName'),
                                    prefixIcon: const Icon(Icons.person,
                                        color: Colors.blue),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                          color: Colors.blue.shade700,
                                          width: 2),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return _translate('enterHeadName');
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _contactController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(1),
                                  decoration: InputDecoration(
                                    labelText: _translate('contact'),
                                    prefixIcon: const Icon(Icons.phone,
                                        color: Colors.green),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  keyboardType: TextInputType.phone,
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _addressController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(2),
                                  decoration: InputDecoration(
                                    labelText: _translate('address'),
                                    prefixIcon: const Icon(Icons.home,
                                        color: Colors.orange),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  maxLines: 2,
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _jobController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(3),
                                  decoration: InputDecoration(
                                    labelText: _translate('job'),
                                    prefixIcon: const Icon(Icons.work,
                                        color: Colors.brown),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _educationController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(4),
                                  decoration: InputDecoration(
                                    labelText: _translate('education'),
                                    prefixIcon: const Icon(Icons.school,
                                        color: Colors.teal),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<String>(
                                  value: _selectedGender,
                                  decoration: InputDecoration(
                                    labelText: _translate('gender'),
                                    prefixIcon: const Icon(Icons.people,
                                        color: Colors.purple),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  items: [
                                    _translate('male'),
                                    _translate('female'),
                                    _translate('other')
                                  ].map((gender) {
                                    return DropdownMenuItem(
                                      value: gender == _translate('male')
                                          ? 'Male'
                                          : gender == _translate('female')
                                              ? 'Female'
                                              : 'Other',
                                      child: Text(gender),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedGender = value!;
                                    });
                                  },
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<String>(
                                  value: _selectedBloodGroup,
                                  decoration: InputDecoration(
                                    labelText: _translate('bloodGroup'),
                                    prefixIcon: const Icon(Icons.bloodtype,
                                        color: Colors.red),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  items: _bloodGroups.map((bloodGroup) {
                                    return DropdownMenuItem(
                                      value: bloodGroup,
                                      child: Text(bloodGroup),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedBloodGroup = value!;
                                    });
                                  },
                                ),
                                const SizedBox(height: 16),
                                DropdownButtonFormField<String>(
                                  value: _selectedUnit,
                                  decoration: InputDecoration(
                                    labelText: _translate('unit'),
                                    prefixIcon: const Icon(Icons.group_work,
                                        color: Colors.blue),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  items: _units.map((unit) {
                                    return DropdownMenuItem(
                                      value: unit,
                                      child: Text(unit),
                                    );
                                  }).toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedUnit = value!;
                                    });
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _debtController,
                                  decoration: InputDecoration(
                                    labelText: _translate('debtAmount'),
                                    prefixIcon: const Icon(Icons.attach_money,
                                        color: Colors.red),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    filled: true,
                                    fillColor: Colors.grey.shade100,
                                    hintStyle:
                                        TextStyle(color: Colors.grey.shade600),
                                  ),
                                  enabled: false,
                                  keyboardType: TextInputType.number,
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return _translate('enterDebtAmount');
                                    }
                                    if (double.tryParse(value) == null) {
                                      return _translate('enterValidNumber');
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                InkWell(
                                  onTap: () async {
                                    final date = await showDatePicker(
                                      context: context,
                                      initialDate:
                                          _selectedDob ?? DateTime.now(),
                                      firstDate: DateTime(1900),
                                      lastDate: DateTime.now(),
                                      builder: (context, child) {
                                        return Theme(
                                          data: Theme.of(context).copyWith(
                                            colorScheme:
                                                const ColorScheme.light(
                                              primary: Colors.blue,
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
                                        _selectedDob = date;
                                      });
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: Colors.grey.shade400),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.calendar_today,
                                            color: Colors.indigo),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                _translate('dateOfBirth'),
                                                style: const TextStyle(
                                                  color: Colors.grey,
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 4),
                                              Text(
                                                _selectedDob == null
                                                    ? _translate('notSelected')
                                                    : DateFormat('dd/MM/yyyy')
                                                        .format(_selectedDob!),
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
                        const SizedBox(height: 24),
                        _keyboardHelper.buildFocusedButton(
                          index: 0,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.save),
                            label: Text(
                              _translate('saveChanges'),
                              style: const TextStyle(fontSize: 16),
                            ),
                            onPressed: _saveFamily,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                vertical: 16,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
