import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../models/member.dart';
import '../services/database_service.dart';
import '../utils/keyboard_navigation_helper.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class EditMemberScreen extends StatefulWidget {
  final Member? member;
  final String? familyId;

  // Constructor for editing existing member
  const EditMemberScreen({
    super.key,
    this.member,
    this.familyId,
  }) : assert(member != null || familyId != null,
            'Either member or familyId must be provided');

  @override
  State<EditMemberScreen> createState() => _EditMemberScreenState();
}

class _EditMemberScreenState extends State<EditMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  final DatabaseService _databaseService = DatabaseService();
  final _keyboardHelper = KeyboardNavigationHelper();
  bool _isLoading = false;
  bool get _isNewMember => widget.member == null;

  // Translations map - made static for better performance
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'addNewMember': 'Add New Member',
      'editMember': 'Edit Member',
      'goToDashboard': 'Go to Dashboard',
      'memberInformation': 'Member Information',
      'memberName': 'Member Name',
      'enterMemberName': 'Please enter member name',
      'relationToHead': 'Relation to Head',
      'enterRelation': 'Please enter relation',
      'gender': 'Gender',
      'bloodGroup': 'Blood Group',
      'education': 'Education',
      'contact': 'Contact',
      'job': 'Job',
      'dateOfBirth': 'Date of Birth',
      'notSelected': 'Not selected',
      'addMember': 'Add Member',
      'saveChanges': 'Save Changes',
      'memberAdded': 'Member added successfully',
      'memberUpdated': 'Member updated successfully',
      'errorSaving': 'Error saving member data',
      'male': 'Male',
      'female': 'Female',
      'other': 'Other'
    },
    'ml': {
      'addNewMember': 'പുതിയ അംഗത്തെ ചേർക്കുക',
      'editMember': 'അംഗത്തിന്റെ വിവരങ്ങൾ എഡിറ്റ് ചെയ്യുക',
      'goToDashboard': 'ഡാഷ്ബോർഡിലേക്ക് പോകുക',
      'memberInformation': 'അംഗത്തിന്റെ വിവരങ്ങൾ',
      'memberName': 'അംഗത്തിന്റെ പേര്',
      'enterMemberName': 'അംഗത്തിന്റെ പേര് നൽകുക',
      'relationToHead': 'കുടുംബനാഥനുമായുള്ള ബന്ധം',
      'enterRelation': 'ബന്ധം നൽകുക',
      'gender': 'ലിംഗം',
      'bloodGroup': 'രക്തഗ്രൂപ്പ്',
      'education': 'വിദ്യാഭ്യാസം',
      'contact': 'കോൺടാക്റ്റ്',
      'job': 'ജോലി',
      'dateOfBirth': 'ജനനത്തീയതി',
      'notSelected': 'തിരഞ്ഞെടുത്തിട്ടില്ല',
      'addMember': 'അംഗത്തെ ചേർക്കുക',
      'saveChanges': 'മാറ്റങ്ങൾ സേവ് ചെയ്യുക',
      'memberAdded': 'അംഗത്തെ വിജയകരമായി ചേർത്തു',
      'memberUpdated': 'അംഗത്തിന്റെ വിവരങ്ങൾ വിജയകരമായി അപ്ഡേറ്റ് ചെയ്തു',
      'errorSaving': 'അംഗത്തിന്റെ വിവരങ്ങൾ സേവ് ചെയ്യുന്നതിൽ പിശക്',
      'male': 'പുരുഷൻ',
      'female': 'സ്ത്രീ',
      'other': 'മറ്റുള്ളവ'
    }
  };

  // Helper function to get translations
  String _translate(String key) {
    return _translations[
            context.read<LanguageProvider>().isEnglish ? 'en' : 'ml']?[key] ??
        key;
  }

  // Member form controllers
  late final TextEditingController _memberNameController;
  late final TextEditingController _contactController;
  late final TextEditingController _jobController;
  late final TextEditingController _relationController;
  late final TextEditingController _educationController;
  late String _selectedGender;
  late String _selectedBloodGroup;
  DateTime? _selectedDob;

  // Blood group options - made static const for better performance
  static const List<String> _bloodGroups = [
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

  @override
  void initState() {
    super.initState();

    // Initialize keyboard navigation: 5 text fields, 1 button (Save/Add)
    _keyboardHelper.initialize(buttonCount: 1, textFieldCount: 5);

    // Initialize controllers with member data or empty values for new member
    if (_isNewMember) {
      _memberNameController = TextEditingController();
      _contactController = TextEditingController();
      _jobController = TextEditingController();
      _relationController = TextEditingController();
      _educationController = TextEditingController();
      _selectedGender = 'Male';
      _selectedBloodGroup = 'Unknown';
      _selectedDob = null;
    } else {
      _memberNameController =
          TextEditingController(text: widget.member!.memberName);
      _contactController =
          TextEditingController(text: widget.member!.contact ?? '');
      _jobController = TextEditingController(text: widget.member!.job ?? '');
      _relationController =
          TextEditingController(text: widget.member!.relation ?? '');
      _educationController =
          TextEditingController(text: widget.member!.education ?? '');
      _selectedGender = widget.member!.gender ?? 'Male';
      _selectedBloodGroup = widget.member!.bloodGroup ?? 'Unknown';
      _selectedDob = widget.member!.dob;
    }
  }

  @override
  void dispose() {
    _keyboardHelper.dispose();
    _memberNameController.dispose();
    _contactController.dispose();
    _jobController.dispose();
    _relationController.dispose();
    _educationController.dispose();
    super.dispose();
  }

  String get _getFamilyId {
    return widget.member?.familyId ?? widget.familyId!;
  }

  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Save/Add Member button
        if (!_isLoading) {
          _saveMember();
        }
        break;
    }
  }

  void _onTextFieldActivated(int textFieldIndex) {
    // Move to next text field or submit form on last field
    if (textFieldIndex < 4) {
      final nextFocus =
          _keyboardHelper.getTextFieldFocusNode(textFieldIndex + 1);
      nextFocus?.requestFocus();
    } else {
      // Last field - save member
      if (!_isLoading) {
        _saveMember();
      }
    }
  }

  void _onEscape() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<void> _saveMember() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final action = _isNewMember ? 'Adding' : 'Updating';
      developer.log('$action member for family ID: $_getFamilyId',
          name: 'EditMemberScreen');

      // Create member object
      final member = Member(
        memberId: _isNewMember ? null : widget.member!.memberId,
        familyId: _getFamilyId,
        memberName: _memberNameController.text,
        gender: _selectedGender,
        contact:
            _contactController.text.isNotEmpty ? _contactController.text : null,
        job: _jobController.text.isNotEmpty ? _jobController.text : null,
        relation: _relationController.text.isNotEmpty
            ? _relationController.text
            : null,
        dob: _selectedDob,
        bloodGroup: _selectedBloodGroup,
        education: _educationController.text.isNotEmpty
            ? _educationController.text
            : null,
      );

      // Log member details
      developer.log('Member details: ${member.toMap()}',
          name: 'EditMemberScreen');

      // Save member to database
      if (_isNewMember) {
        await _databaseService.insertMember(member);
        developer.log('Member added successfully', name: 'EditMemberScreen');
      } else {
        await _databaseService.updateMember(member);
        developer.log('Member updated successfully', name: 'EditMemberScreen');
      }

      if (mounted) {
        final message = _isNewMember
            ? _translate('memberAdded')
            : _translate('memberUpdated');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e, stackTrace) {
      developer.log('Error saving member data',
          name: 'EditMemberScreen', error: e, stackTrace: stackTrace);
      if (kDebugMode) {
        developer.log('ERROR: Failed to save member data: $e',
            name: 'EditMemberScreen');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_translate('errorSaving')}: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.member == null
              ? _translate('addNewMember')
              : _translate('editMember'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: Colors.amber.shade800,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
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
                    colors: [Colors.amber.withValues(alpha: 0.1), Colors.white],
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
                                    Icon(Icons.person,
                                        size: 28, color: Colors.amber.shade700),
                                    const SizedBox(width: 10),
                                    Text(
                                      _translate('memberInformation'),
                                      style: TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.amber.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                TextFormField(
                                  controller: _memberNameController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(0),
                                  decoration: InputDecoration(
                                    labelText: _translate('memberName'),
                                    prefixIcon: const Icon(Icons.person,
                                        color: Colors.blue),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                          color: Colors.amber.shade700,
                                          width: 2),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return _translate('enterMemberName');
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _relationController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(1),
                                  decoration: InputDecoration(
                                    labelText: _translate('relationToHead'),
                                    prefixIcon: const Icon(Icons.people_alt,
                                        color: Colors.orange),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide(
                                          color: Colors.amber.shade700,
                                          width: 2),
                                    ),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return _translate('enterRelation');
                                    }
                                    return null;
                                  },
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
                                TextFormField(
                                  controller: _educationController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(2),
                                  decoration: InputDecoration(
                                    labelText: _translate('education'),
                                    prefixIcon: const Icon(Icons.school,
                                        color: Colors.indigo),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _contactController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(3),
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
                                  controller: _jobController,
                                  focusNode:
                                      _keyboardHelper.getTextFieldFocusNode(4),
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
                                              primary: Colors.amber,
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
                            icon: Icon(
                                _isNewMember ? Icons.person_add : Icons.save),
                            label: Text(
                              _isNewMember
                                  ? _translate('addMember')
                                  : _translate('saveChanges'),
                              style: const TextStyle(fontSize: 16),
                            ),
                            onPressed: _saveMember,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber,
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
