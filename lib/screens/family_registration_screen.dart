import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:developer' as developer;
import 'package:provider/provider.dart';
import '../models/family.dart';
import '../models/member.dart';
import '../services/database_service.dart';
import '../utils/keyboard_navigation_helper.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/language_provider.dart';
import 'package:flutter/foundation.dart';

class FamilyRegistrationScreen extends StatefulWidget {
  const FamilyRegistrationScreen({super.key});

  @override
  State<FamilyRegistrationScreen> createState() =>
      _FamilyRegistrationScreenState();
}

class _FamilyRegistrationScreenState extends State<FamilyRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _memberFormKey = GlobalKey<FormState>();
  final _keyboardHelper = KeyboardNavigationHelper();

  // Translations map
  final Map<String, Map<String, String>> _translations = {
    'en': {
      'familyRegistration': 'Family Registration',
      'familyDetails': 'Family Details',
      'familyId': 'Family ID',
      'headName': 'Head Name',
      'contact': 'Contact',
      'address': 'Address',
      'job': 'Job',
      'gender': 'Gender',
      'debtAmount': 'Debt Amount',
      'bloodGroup': 'Blood Group',
      'education': 'Education',
      'unit': 'Unit',
      'dateOfBirth': 'Date of Birth',
      'notSelected': 'Not selected',
      'saveFamily': 'Save Family',
      'familyMembers': 'Family Members',
      'addMember': 'Add Member',
      'noMembersYet': 'No members added yet',
      'howToAdd': 'How to add members:',
      'addSteps': '1. Enter a Family ID\n2. Click "Add Member" button',
      'relation': 'Relation to Head',
      'cancel': 'Cancel',
      'male': 'Male',
      'female': 'Female',
      'other': 'Other',
      'processingRequest': 'Processing your request...',
    },
    'ml': {
      'familyRegistration': 'കുടുംബ രജിസ്ട്രേഷൻ',
      'familyDetails': 'കുടുംബ വിവരങ്ങൾ',
      'familyId': 'കുടുംബ ഐഡി',
      'headName': 'മുതിർന്നാളുടെ പേര്',
      'contact': 'കോൺടാക്റ്റ്',
      'address': 'വിലാസം',
      'job': 'ജോലി',
      'gender': 'ലിംഗം',
      'debtAmount': 'കടം തുക',
      'bloodGroup': 'രക്ത ഗ്രൂപ്പ്',
      'education': 'വിദ്യാഭ്യാസം',
      'unit': 'കുടുംബയൂണിറ്റ്',
      'dateOfBirth': 'ജനനത്തീയതി',
      'notSelected': 'തിരഞ്ഞെടുത്തിട്ടില്ല',
      'saveFamily': 'കുടുംബം സേവ് ചെയ്യുക',
      'familyMembers': 'കുടുംബാംഗങ്ങൾ',
      'addMember': 'അംഗത്തെ ചേർക്കുക',
      'noMembersYet': 'ഇതുവരെ അംഗങ്ങളെ ചേർത്തിട്ടില്ല',
      'howToAdd': 'അംഗങ്ങളെ എങ്ങനെ ചേർക്കാം:',
      'addSteps':
          '1. കുടുംബ ഐഡി നൽകുക\n2. "അംഗത്തെ ചേർക്കുക" ബട്ടൺ ക്ലിക്ക് ചെയ്യുക',
      'relation': 'ഗൃഹനാഥനുമായി ഉള്ള ബന്ധം',
      'cancel': 'റദ്ദാക്കുക',
      'male': 'പുരുഷൻ',
      'female': 'സ്ത്രീ',
      'other': 'മറ്റുള്ളവ',
      'processingRequest': 'നിങ്ങളുടെ അഭ്യർത്ഥന പ്രോസസ്സ് ചെയ്യുന്നു...',
    },
  };

  String _translate(String key) {
    return _translations[
            context.watch<LanguageProvider>().isEnglish ? 'en' : 'ml']?[key] ??
        key;
  }

  // Family form controllers
  final _familyIdController = TextEditingController();
  final _headNameController = TextEditingController();
  final _contactController = TextEditingController();
  final _addressController = TextEditingController();
  final _jobController = TextEditingController();
  String _selectedGender = 'Male';
  final _debtController = TextEditingController(text: '0');
  DateTime? _selectedDob;
  String _selectedBloodGroup = 'A+';
  final _educationController = TextEditingController();
  String _selectedUnit = 'കുമാരനാശാൻ കുടുംബയൂണിറ്റ്';

  // Family members list
  final List<Member> _members = [];

  // Member form controllers
  final _memberNameController = TextEditingController();
  final _memberContactController = TextEditingController();
  final _memberJobController = TextEditingController();
  final _memberRelationController = TextEditingController();
  String _memberSelectedGender = 'Male';
  DateTime? _memberSelectedDob;
  String _memberSelectedBloodGroup = 'A+';
  final _memberEducationController = TextEditingController();

  final DatabaseService _databaseService = DatabaseService();
  bool _isLoading = false;

  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Save Family button
        if (!_isLoading) {
          _saveFamilyWithMembers();
        }
        break;
      case 1: // Add Member button
        if (_familyIdController.text.isNotEmpty) {
          _showAddMemberDialog();
        }
        break;
    }
  }

  void _onTextFieldActivated(int textFieldIndex) {
    // Move to next text field or submit form on last field
    if (textFieldIndex < 7) {
      final nextFocus =
          _keyboardHelper.getTextFieldFocusNode(textFieldIndex + 1);
      nextFocus?.requestFocus();
    } else {
      // Last field - save family
      if (!_isLoading) {
        _saveFamilyWithMembers();
      }
    }
  }

  void _onEscape() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  void initState() {
    super.initState();
    // Initialize keyboard navigation: 8 text fields, 2 buttons (Save Family, Add Member)
    _keyboardHelper.initialize(buttonCount: 2, textFieldCount: 8);

    // Add listener to update UI when family ID changes
    _familyIdController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _keyboardHelper.dispose();
    _familyIdController.dispose();
    _headNameController.dispose();
    _contactController.dispose();
    _addressController.dispose();
    _jobController.dispose();
    _debtController.dispose();
    _educationController.dispose();
    _memberNameController.dispose();
    _memberContactController.dispose();
    _memberJobController.dispose();
    _memberRelationController.dispose();
    _memberEducationController.dispose();
    super.dispose();
  }

  Future<void> _saveFamilyWithMembers() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      developer.log('Creating family with ID: ${_familyIdController.text}',
          name: 'FamilyRegistration');

      // Check if family ID already exists
      final existingFamily =
          await _databaseService.getFamily(_familyIdController.text);
      if (existingFamily != null) {
        setState(() {
          _isLoading = false;
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  'ഫാമിലി ഐഡി ${_familyIdController.text} നിലവിലുണ്ട്. ദയവായി മറ്റൊരു ഐഡി ഉപയോഗിക്കുക.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Create family object
      final family = Family(
        familyId: _familyIdController.text,
        headName: _headNameController.text,
        contact: _contactController.text,
        address: _addressController.text,
        job: _jobController.text,
        gender: _selectedGender,
        debt: double.tryParse(_debtController.text) ?? 0,
        initialDebt: double.tryParse(_debtController.text) ?? 0,
        regDebt: double.tryParse(_debtController.text) ?? 0,
        dob: _selectedDob,
        bloodGroup: _selectedBloodGroup,
        education: _educationController.text,
        unit: _selectedUnit,
      );

      // Log family details
      developer.log('Family details: ${family.toMap()}',
          name: 'FamilyRegistration');

      // Save family to database
      await _databaseService.insertFamily(family);
      developer.log('Successfully saved family to database',
          name: 'FamilyRegistration');

      // Save all members
      for (final member in _members) {
        developer.log('Saving member: ${member.memberName}',
            name: 'FamilyRegistration');
        await _databaseService.insertMember(member);
      }

      if (_members.isNotEmpty) {
        developer.log(
            'Successfully saved ${_members.length} members to database',
            name: 'FamilyRegistration');
      } else {
        developer.log('No family members to save', name: 'FamilyRegistration');
      }

      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Family registered successfully'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e, stackTrace) {
      // Log error details
      developer.log('Error saving family data',
          name: 'FamilyRegistration', error: e, stackTrace: stackTrace);
      if (kDebugMode)
        developer.log('ERROR: Failed to save family data: $e',
            name: 'FamilyRegistrationScreen');
      if (kDebugMode)
        developer.log('Stack trace: $stackTrace',
            name: 'FamilyRegistrationScreen');

      setState(() {
        _isLoading = false;
      });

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

  void _showAddMemberDialog() {
    _memberNameController.clear();
    _memberContactController.clear();
    _memberJobController.clear();
    _memberRelationController.clear();
    _memberEducationController.clear();
    _memberSelectedGender = 'Male';
    _memberSelectedBloodGroup = 'A+';
    _memberSelectedDob = null;

    developer.log(
        'Opening add member dialog for family ID: ${_familyIdController.text}',
        name: 'FamilyRegistration');

    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.deepPurple.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.person_add_rounded,
                    color: Colors.deepPurple.shade600,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Add Family Member',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Colors.deepPurple.shade700,
                  ),
                ),
              ],
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            content: SingleChildScrollView(
              child: Form(
                key: _memberFormKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _memberNameController,
                      decoration: InputDecoration(
                        labelText: 'Member Name',
                        prefixIcon: Icon(
                          Icons.person_rounded,
                          color: Colors.indigo.shade600,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.indigo.shade600,
                            width: 2,
                          ),
                        ),
                      ),
                      style: GoogleFonts.poppins(fontSize: 15),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter member name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _memberSelectedGender,
                      decoration: InputDecoration(
                        labelText: 'Gender',
                        prefixIcon: Icon(
                          Icons.people_rounded,
                          color: Colors.indigo.shade600,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.indigo.shade600,
                            width: 2,
                          ),
                        ),
                      ),
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        color: Colors.grey.shade800,
                      ),
                      dropdownColor: Colors.white,
                      items: ['Male', 'Female', 'Other'].map((gender) {
                        return DropdownMenuItem(
                          value: gender,
                          child: Text(gender),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          _memberSelectedGender = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _memberContactController,
                      decoration: InputDecoration(
                        labelText: 'Contact',
                        prefixIcon: Icon(
                          Icons.phone_rounded,
                          color: Colors.indigo.shade600,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.indigo.shade600,
                            width: 2,
                          ),
                        ),
                      ),
                      style: GoogleFonts.poppins(fontSize: 15),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _memberJobController,
                      decoration: InputDecoration(
                        labelText: 'Job',
                        prefixIcon: Icon(
                          Icons.work_rounded,
                          color: Colors.indigo.shade600,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.indigo.shade600,
                            width: 2,
                          ),
                        ),
                      ),
                      style: GoogleFonts.poppins(fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _memberRelationController,
                      decoration: InputDecoration(
                        labelText: 'Relation to Head',
                        prefixIcon: Icon(
                          Icons.people_alt_rounded,
                          color: Colors.indigo.shade600,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.indigo.shade600,
                            width: 2,
                          ),
                        ),
                      ),
                      style: GoogleFonts.poppins(fontSize: 15),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter relation';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _memberSelectedBloodGroup,
                      decoration: InputDecoration(
                        labelText: 'Blood Group',
                        prefixIcon: Icon(
                          Icons.bloodtype_rounded,
                          color: Colors.indigo.shade600,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.indigo.shade600,
                            width: 2,
                          ),
                        ),
                      ),
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        color: Colors.grey.shade800,
                      ),
                      dropdownColor: Colors.white,
                      items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                          .map((bloodGroup) {
                        return DropdownMenuItem(
                          value: bloodGroup,
                          child: Text(bloodGroup),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setDialogState(() {
                          _memberSelectedBloodGroup = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _memberEducationController,
                      decoration: InputDecoration(
                        labelText: 'Education',
                        prefixIcon: Icon(
                          Icons.school_rounded,
                          color: Colors.indigo.shade600,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: Colors.indigo.shade600,
                            width: 2,
                          ),
                        ),
                      ),
                      style: GoogleFonts.poppins(fontSize: 15),
                    ),
                    const SizedBox(height: 16),
                    InkWell(
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: DateTime.now(),
                          firstDate: DateTime(1900),
                          lastDate: DateTime.now(),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: ColorScheme.light(
                                  primary: Colors.indigo.shade600,
                                  onPrimary: Colors.white,
                                  onSurface: Colors.black,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (date != null) {
                          // Update state inside StatefulBuilder
                          setDialogState(() {
                            _memberSelectedDob = date;
                          });
                          developer.log(
                              'Member DOB selected: ${date.toString()}',
                              name: 'FamilyRegistration');
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today_rounded,
                              color: Colors.indigo.shade600,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Date of Birth',
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _memberSelectedDob == null
                                        ? 'Not selected'
                                        : DateFormat('dd MMMM, yyyy')
                                            .format(_memberSelectedDob!),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      color: Colors.grey.shade800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down,
                              color: Colors.grey.shade600,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton.icon(
                icon: Icon(
                  Icons.cancel_outlined,
                  color: Colors.grey.shade700,
                ),
                label: Text(
                  'Cancel',
                  style: GoogleFonts.poppins(
                    color: Colors.grey.shade700,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onPressed: () => Navigator.pop(context),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: Text(
                  'Add Member',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.deepPurple.shade600,
                  foregroundColor: Colors.white,
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                onPressed: _addMember,
              ),
            ],
          );
        },
      ),
    );
  }

  void _addMember() {
    if (!_memberFormKey.currentState!.validate()) {
      return;
    }

    final member = Member(
      familyId: _familyIdController.text,
      memberName: _memberNameController.text,
      gender: _memberSelectedGender,
      contact: _memberContactController.text,
      job: _memberJobController.text,
      relation: _memberRelationController.text,
      dob: _memberSelectedDob,
      bloodGroup: _memberSelectedBloodGroup,
      education: _memberEducationController.text,
    );

    setState(() {
      _members.add(member);
    });

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.indigo.shade700;
    final secondaryColor = Colors.deepPurple.shade600;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _translate('familyRegistration'),
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Language Toggle Button
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Text(
                context.watch<LanguageProvider>().isEnglish ? 'EN' : 'ML',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              tooltip: context.watch<LanguageProvider>().isEnglish
                  ? 'Switch to Malayalam'
                  : 'Switch to English',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.2),
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                context.read<LanguageProvider>().toggleLanguage();
              },
            ),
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
                    CircularProgressIndicator(
                      color: primaryColor,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _translate('processingRequest'),
                      style: GoogleFonts.poppins(
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              )
            : Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      primaryColor.withValues(alpha: 0.05),
                      Colors.white
                    ],
                    stops: const [0.0, 0.4],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Family registration form
                      Expanded(
                        flex: 2,
                        child: Card(
                          elevation: 4,
                          shadowColor: Colors.black.withValues(alpha: 0.1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Form(
                              key: _formKey,
                              child: ListView(
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(10),
                                        decoration: BoxDecoration(
                                          color: primaryColor.withValues(
                                              alpha: 0.1),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: Icon(
                                          Icons.family_restroom_rounded,
                                          color: primaryColor,
                                          size: 26,
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Text(
                                        _translate('familyDetails'),
                                        style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                          color: primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 24),
                                  TextFormField(
                                    controller: _familyIdController,
                                    focusNode: _keyboardHelper
                                        .getTextFieldFocusNode(0),
                                    decoration: InputDecoration(
                                      labelText: _translate('familyId'),
                                      hintText: 'E.g., FAM001',
                                      prefixIcon: Icon(
                                        Icons.badge_rounded,
                                        color:
                                            primaryColor.withValues(alpha: 0.7),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: primaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      floatingLabelStyle:
                                          TextStyle(color: primaryColor),
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please enter family ID';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _headNameController,
                                    focusNode: _keyboardHelper
                                        .getTextFieldFocusNode(1),
                                    decoration: InputDecoration(
                                      labelText: _translate('headName'),
                                      prefixIcon: Icon(
                                        Icons.person_rounded,
                                        color:
                                            primaryColor.withValues(alpha: 0.7),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: primaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      floatingLabelStyle:
                                          TextStyle(color: primaryColor),
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return 'Please enter head name';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _contactController,
                                    focusNode: _keyboardHelper
                                        .getTextFieldFocusNode(2),
                                    decoration: InputDecoration(
                                      labelText: _translate('contact'),
                                      prefixIcon: Icon(
                                        Icons.phone_rounded,
                                        color:
                                            primaryColor.withValues(alpha: 0.7),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: primaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      floatingLabelStyle:
                                          TextStyle(color: primaryColor),
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                    ),
                                    keyboardType: TextInputType.phone,
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _addressController,
                                    focusNode: _keyboardHelper
                                        .getTextFieldFocusNode(3),
                                    decoration: InputDecoration(
                                      labelText: _translate('address'),
                                      prefixIcon: Icon(
                                        Icons.home_rounded,
                                        color:
                                            primaryColor.withValues(alpha: 0.7),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: primaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      floatingLabelStyle:
                                          TextStyle(color: primaryColor),
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                    ),
                                    maxLines: 2,
                                  ),
                                  const SizedBox(height: 16),
                                  TextFormField(
                                    controller: _jobController,
                                    focusNode: _keyboardHelper
                                        .getTextFieldFocusNode(4),
                                    decoration: InputDecoration(
                                      labelText: _translate('job'),
                                      prefixIcon: Icon(
                                        Icons.work_rounded,
                                        color:
                                            primaryColor.withValues(alpha: 0.7),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: primaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      floatingLabelStyle:
                                          TextStyle(color: primaryColor),
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  DropdownButtonFormField<String>(
                                    value: _selectedGender,
                                    decoration: InputDecoration(
                                      labelText: _translate('gender'),
                                      prefixIcon: Icon(
                                        Icons.people_rounded,
                                        color:
                                            primaryColor.withValues(alpha: 0.7),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: primaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      floatingLabelStyle:
                                          TextStyle(color: primaryColor),
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      color: Colors.grey.shade800,
                                    ),
                                    dropdownColor: Colors.white,
                                    items: ['Male', 'Female', 'Other']
                                        .map((gender) {
                                      return DropdownMenuItem(
                                        value: gender,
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
                                  TextFormField(
                                    controller: _debtController,
                                    focusNode: _keyboardHelper
                                        .getTextFieldFocusNode(5),
                                    decoration: InputDecoration(
                                      labelText: _translate('debtAmount'),
                                      prefixIcon: Icon(
                                        Icons.currency_rupee_rounded,
                                        color:
                                            primaryColor.withValues(alpha: 0.7),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: primaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      floatingLabelStyle:
                                          TextStyle(color: primaryColor),
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                    ),
                                    keyboardType: TextInputType.number,
                                  ),
                                  const SizedBox(height: 16),
                                  DropdownButtonFormField<String>(
                                    value: _selectedBloodGroup,
                                    decoration: InputDecoration(
                                      labelText: _translate('bloodGroup'),
                                      prefixIcon: Icon(
                                        Icons.bloodtype_rounded,
                                        color: Colors.indigo.shade600,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: Colors.indigo.shade600,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      color: Colors.grey.shade800,
                                    ),
                                    dropdownColor: Colors.white,
                                    items: [
                                      'A+',
                                      'A-',
                                      'B+',
                                      'B-',
                                      'AB+',
                                      'AB-',
                                      'O+',
                                      'O-'
                                    ].map((bloodGroup) {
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
                                    focusNode: _keyboardHelper
                                        .getTextFieldFocusNode(6),
                                    decoration: InputDecoration(
                                      labelText: _translate('education'),
                                      prefixIcon: Icon(
                                        Icons.school_rounded,
                                        color: Colors.indigo.shade600,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: Colors.indigo.shade600,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                    style: GoogleFonts.poppins(fontSize: 16),
                                  ),
                                  const SizedBox(height: 16),
                                  DropdownButtonFormField<String>(
                                    value: _selectedUnit,
                                    decoration: InputDecoration(
                                      labelText: _translate('unit'),
                                      prefixIcon: Icon(
                                        Icons.home_work_rounded,
                                        color:
                                            primaryColor.withValues(alpha: 0.7),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: primaryColor,
                                          width: 2,
                                        ),
                                      ),
                                      floatingLabelStyle:
                                          TextStyle(color: primaryColor),
                                    ),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      color: Colors.grey.shade800,
                                    ),
                                    dropdownColor: Colors.white,
                                    items: [
                                      'കുമാരനാശാൻ കുടുംബയൂണിറ്റ്',
                                      'ഗുരുകുലം കുടുംബയൂണിറ്റ്',
                                      'ടി കെ മാധവൻ കുടുംബയൂണിറ്റ്',
                                      'ഡോക്ടർ പൽപ്പു കുടുംബയൂണിറ്റ്',
                                      'വയല്‍വാരം കുടുംബയൂണിറ്റ്'
                                    ].map((unit) {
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
                                  InkWell(
                                    onTap: () async {
                                      final date = await showDatePicker(
                                        context: context,
                                        initialDate: DateTime.now(),
                                        firstDate: DateTime(1900),
                                        lastDate: DateTime.now(),
                                        builder: (context, child) {
                                          return Theme(
                                            data: Theme.of(context).copyWith(
                                              colorScheme: ColorScheme.light(
                                                primary: primaryColor,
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
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 16,
                                        horizontal: 16,
                                      ),
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                            color: Colors.grey.shade400),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.calendar_today_rounded,
                                            color: primaryColor.withValues(
                                                alpha: 0.7),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  _translate('dateOfBirth'),
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 12,
                                                    color: Colors.grey.shade600,
                                                  ),
                                                ),
                                                const SizedBox(height: 4),
                                                Text(
                                                  _selectedDob == null
                                                      ? _translate(
                                                          'notSelected')
                                                      : DateFormat(
                                                              'dd MMMM, yyyy')
                                                          .format(
                                                              _selectedDob!),
                                                  style: GoogleFonts.poppins(
                                                    fontSize: 15,
                                                    color: Colors.grey.shade800,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            Icons.arrow_drop_down,
                                            color: Colors.grey.shade600,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 32),
                                  SizedBox(
                                    width: double.infinity,
                                    height: 50,
                                    child: _keyboardHelper.buildFocusedButton(
                                      index: 0,
                                      child: ElevatedButton.icon(
                                        icon: const Icon(Icons.save_rounded),
                                        label: Text(
                                          _translate('saveFamily'),
                                          style: GoogleFonts.poppins(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        onPressed: _saveFamilyWithMembers,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: primaryColor,
                                          foregroundColor: Colors.white,
                                          elevation: 2,
                                          shadowColor: primaryColor.withValues(
                                              alpha: 0.3),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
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
                      const SizedBox(width: 20),
                      // Members list view
                      Expanded(
                        flex: 2,
                        child: Card(
                          elevation: 4,
                          shadowColor: Colors.black.withValues(alpha: 0.1),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: secondaryColor.withValues(
                                                alpha: 0.1),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          child: Icon(
                                            Icons.group_rounded,
                                            color: secondaryColor,
                                            size: 26,
                                          ),
                                        ),
                                        const SizedBox(width: 14),
                                        Text(
                                          _translate('familyMembers'),
                                          style: GoogleFonts.poppins(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: secondaryColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                    _keyboardHelper.buildFocusedButton(
                                      index: 1,
                                      child: ElevatedButton.icon(
                                        onPressed:
                                            _familyIdController.text.isEmpty
                                                ? null
                                                : _showAddMemberDialog,
                                        icon: const Icon(
                                            Icons.person_add_rounded),
                                        label: Text(_translate('addMember')),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: secondaryColor,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 12,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          disabledBackgroundColor:
                                              Colors.grey.shade300,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                const Divider(),
                                const SizedBox(height: 8),
                                Expanded(
                                  child: _members.isEmpty
                                      ? Center(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Icon(
                                                Icons.people_outline_rounded,
                                                size: 80,
                                                color: Colors.grey.shade300,
                                              ),
                                              const SizedBox(height: 16),
                                              Text(
                                                _translate('noMembersYet'),
                                                style: GoogleFonts.poppins(
                                                  color: Colors.grey.shade600,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                              const SizedBox(height: 24),
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(16),
                                                decoration: BoxDecoration(
                                                  color: secondaryColor
                                                      .withValues(alpha: 0.05),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Column(
                                                  children: [
                                                    Text(
                                                      _translate('howToAdd'),
                                                      style:
                                                          GoogleFonts.poppins(
                                                        color: secondaryColor,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      _translate('addSteps'),
                                                      style:
                                                          GoogleFonts.poppins(
                                                        color: Colors
                                                            .grey.shade700,
                                                        fontSize: 14,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        )
                                      : ListView.separated(
                                          itemCount: _members.length,
                                          separatorBuilder: (context, index) =>
                                              const SizedBox(height: 12),
                                          itemBuilder: (context, index) {
                                            final member = _members[index];
                                            return Card(
                                              elevation: 2,
                                              shadowColor: Colors.black
                                                  .withValues(alpha: 0.1),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: ListTile(
                                                contentPadding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 8,
                                                ),
                                                leading: CircleAvatar(
                                                  backgroundColor:
                                                      secondaryColor.withValues(
                                                          alpha: 0.1),
                                                  child: Icon(
                                                    member.gender == 'Male'
                                                        ? Icons.male_rounded
                                                        : member.gender ==
                                                                'Female'
                                                            ? Icons
                                                                .female_rounded
                                                            : Icons
                                                                .person_rounded,
                                                    color: member.gender ==
                                                            'Male'
                                                        ? Colors.blue.shade700
                                                        : member.gender ==
                                                                'Female'
                                                            ? Colors
                                                                .pink.shade400
                                                            : secondaryColor,
                                                  ),
                                                ),
                                                title: Text(
                                                  member.memberName,
                                                  style: GoogleFonts.poppins(
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                subtitle: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      'Relation: ${member.relation}',
                                                      style:
                                                          GoogleFonts.poppins(
                                                        fontSize: 13,
                                                        color: Colors
                                                            .grey.shade700,
                                                      ),
                                                    ),
                                                    if (member.job != null &&
                                                        member.job!.isNotEmpty)
                                                      Text(
                                                        'Job: ${member.job}',
                                                        style:
                                                            GoogleFonts.poppins(
                                                          fontSize: 13,
                                                          color: Colors
                                                              .grey.shade700,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                                trailing: IconButton(
                                                  icon: const Icon(
                                                    Icons
                                                        .delete_outline_rounded,
                                                    color: Colors.red,
                                                  ),
                                                  onPressed: () {
                                                    setState(() {
                                                      _members.removeAt(index);
                                                    });
                                                  },
                                                  tooltip: 'Remove member',
                                                ),
                                                isThreeLine: true,
                                              ),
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
                  ),
                ),
              ),
      ),
    );
  }
}
