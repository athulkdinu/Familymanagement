import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../models/family.dart';
import '../models/member.dart';
import '../services/database_service.dart';
import '../providers/language_provider.dart';
import 'edit_family_screen.dart';
import 'edit_member_screen.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class FamilyDetailScreen extends StatefulWidget {
  final String familyId;

  const FamilyDetailScreen({
    super.key,
    required this.familyId,
  });

  @override
  State<FamilyDetailScreen> createState() => _FamilyDetailScreenState();
}

class _FamilyDetailScreenState extends State<FamilyDetailScreen> {
  final DatabaseService _databaseService = DatabaseService();
  bool _isLoading = true;
  Family? _family;
  List<Member> _members = [];

  // Translations map
  final Map<String, Map<String, String>> _translations = {
    'en': {
      'familyDetails': 'Family Details',
      'editFamily': 'Edit Family',
      'refresh': 'Refresh',
      'goToDashboard': 'Go to Dashboard',
      'addFamilyMember': 'Add Family Member',
      'loadingInfo': 'Loading family information...',
      'familyNotFound': 'Family not found',
      'goBack': 'Go Back',
      'head': 'Head',
      'member': 'Member',
      'name': 'Name',
      'relation': 'Relation',
      'gender': 'Gender',
      'age': 'Age',
      'phone': 'Phone',
      'occupation': 'Occupation',
      'bloodGroup': 'Blood Group',
      'education': 'Education',
      'actions': 'Actions',
      'editMember': 'Edit Member',
      'editFamilyHead': 'Edit Family Head',
      'totalMembers': 'Total Members',
      'address': 'Address',
      'unit': 'Unit',
      'notSpecified': 'Not specified',
      'years': 'years',
      'na': 'N/A',
      'deleteMember': 'Delete Member',
      'deleteConfirmTitle': 'Delete Member',
      'deleteConfirmMessage':
          'Are you sure you want to delete this member? This action cannot be undone.',
      'cancel': 'Cancel',
      'delete': 'Delete',
      'memberDeletedSuccess': 'Member deleted successfully',
      'errorDeletingMember': 'Error deleting member',
      'blockFamily': 'Block Family',
      'unblockFamily': 'Unblock Family',
      'blocked': 'Blocked',
      'blockConfirmTitle': 'Block Family',
      'blockConfirmMessage':
          'Are you sure you want to block this family? Blocked families will have restricted access temporarily.',
      'unblockConfirmTitle': 'Unblock Family',
      'unblockConfirmMessage':
          'Are you sure you want to unblock this family? This will restore all access.',
      'familyBlockedSuccess': 'Family blocked successfully',
      'familyUnblockedSuccess': 'Family unblocked successfully',
      'errorBlockingFamily': 'Error blocking family',
      'errorUnblockingFamily': 'Error unblocking family',
    },
    'ml': {
      'familyDetails': 'കുടുംബ വിവരങ്ങൾ',
      'editFamily': 'കുടുംബം എഡിറ്റ് ചെയ്യുക',
      'refresh': 'പുതുക്കുക',
      'goToDashboard': 'ഡാഷ്ബോർഡിലേക്ക് പോകുക',
      'addFamilyMember': 'കുടുംബാംഗത്തെ ചേർക്കുക',
      'loadingInfo': 'കുടുംബ വിവരങ്ങൾ ലോഡ് ചെയ്യുന്നു...',
      'familyNotFound': 'കുടുംബം കണ്ടെത്തിയില്ല',
      'goBack': 'തിരികെ പോകുക',
      'head': 'ഗൃഹനാഥൻ',
      'member': 'അംഗം',
      'name': 'പേര്',
      'relation': 'ബന്ധം',
      'gender': 'ലിംഗം',
      'age': 'വയസ്സ്',
      'phone': 'ഫോൺ',
      'occupation': 'തൊഴിൽ',
      'bloodGroup': 'രക്ത ഗ്രൂപ്പ്',
      'education': 'വിദ്യാഭ്യാസം',
      'actions': 'പ്രവർത്തനങ്ങൾ',
      'editMember': 'അംഗത്തെ എഡിറ്റ് ചെയ്യുക',
      'editFamilyHead': ' ഗൃഹനാഥനെ എഡിറ്റ് ചെയ്യുക',
      'totalMembers': 'ആകെ അംഗങ്ങൾ',
      'address': 'വിലാസം',
      'unit': 'യൂണിറ്റ്',
      'notSpecified': 'വ്യക്തമാക്കിയിട്ടില്ല',
      'years': 'വയസ്സ്',
      'na': 'ലഭ്യമല്ല',
      'deleteMember': 'അംഗത്തെ ഇല്ലാതാക്കുക',
      'deleteConfirmTitle': 'അംഗത്തെ ഇല്ലാതാക്കുക',
      'deleteConfirmMessage':
          'ഈ അംഗത്തെ ഇല്ലാതാക്കണമെന്ന് ഉറപ്പാണോ? ഈ പ്രവർത്തനം പഴയപടിയാക്കാൻ കഴിയില്ല.',
      'cancel': 'റദ്ദാക്കുക',
      'delete': 'ഇല്ലാതാക്കുക',
      'memberDeletedSuccess': 'അംഗത്തെ വിജയകരമായി ഇല്ലാതാക്കി',
      'errorDeletingMember': 'അംഗത്തെ ഇല്ലാതാക്കുന്നതിൽ പിശക്',
      'blockFamily': 'കുടുംബത്തെ ബ്ലോക്ക് ചെയ്യുക',
      'unblockFamily': 'കുടുംബത്തെ അൺബ്ലോക്ക് ചെയ്യുക',
      'blocked': 'ബ്ലോക്ക് ചെയ്തു',
      'blockConfirmTitle': 'കുടുംബത്തെ ബ്ലോക്ക് ചെയ്യുക',
      'blockConfirmMessage':
          'ഈ കുടുംബത്തെ ബ്ലോക്ക് ചെയ്യണമെന്ന് ഉറപ്പാണോ? ബ്ലോക്ക് ചെയ്ത കുടുംബങ്ങൾക്ക് താൽക്കാലികമായി പ്രവർത്തനങ്ങൾ പരിമിതപ്പെടുത്തിയിരിക്കും.',
      'unblockConfirmTitle': 'കുടുംബത്തെ അൺബ്ലോക്ക് ചെയ്യുക',
      'unblockConfirmMessage':
          'ഈ കുടുംബത്തെ അൺബ്ലോക്ക് ചെയ്യണമെന്ന് ഉറപ്പാണോ? ഇത് എല്ലാ നിയന്ത്രണങ്ങളും നീക്കം ചെയ്യും.',
      'familyBlockedSuccess': 'കുടുംബത്തെ വിജയകരമായി ബ്ലോക്ക് ചെയ്തു',
      'familyUnblockedSuccess': 'കുടുംബത്തെ വിജയകരമായി അൺബ്ലോക്ക് ചെയ്തു',
      'errorBlockingFamily': 'കുടുംബത്തെ ബ്ലോക്ക് ചെയ്യുന്നതിൽ പിശക്',
      'errorUnblockingFamily': 'കുടുംബത്തെ അൺബ്ലോക്ക് ചെയ്യുന്നതിൽ പിശക്',
    },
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
    _loadFamilyData();
  }

  Future<void> _loadFamilyData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final family = await _databaseService.getFamily(widget.familyId);
      if (family == null) {
        throw Exception('Family not found');
      }

      if (kDebugMode) developer.log('Debug - Family Address: ${family.address}', name: 'FamilyDetailScreen');

      final members =
          await _databaseService.getMembersByFamily(widget.familyId);

      setState(() {
        _family = family;
        _members = members;
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) developer.log('Error loading family data: $e', name: 'FamilyDetailScreen');
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading family data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _editFamily() async {
    if (_family == null) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditFamilyScreen(family: _family!),
      ),
    );

    if (result == true) {
      _loadFamilyData();
    }
  }

  void _editMember(Member member) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditMemberScreen(member: member),
      ),
    );

    if (result == true) {
      _loadFamilyData();
    }
  }

  void _addNewMember() async {
    if (_family == null) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditMemberScreen(
          familyId: _family!.familyId,
        ),
      ),
    );

    if (result == true) {
      _loadFamilyData();
    }
  }

  void _deleteMember(Member member) async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            _translate('deleteConfirmTitle'),
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          content: Text(
            context.watch<LanguageProvider>().isEnglish
                ? 'Are you sure you want to delete ${member.memberName}? This action cannot be undone.'
                : '${member.memberName} നെ ഇല്ലാതാക്കണമെന്ന് ഉറപ്പാണോ? ഈ പ്രവർത്തനം പഴയപടിയാക്കാൻ കഴിയില്ല.',
            style: GoogleFonts.poppins(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                _translate('cancel'),
                style: GoogleFonts.poppins(color: Colors.grey.shade700),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(
                _translate('delete'),
                style: GoogleFonts.poppins(),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        await _databaseService.deleteMember(member.memberId!);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _translate('memberDeletedSuccess'),
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: Colors.green,
            ),
          );
          _loadFamilyData(); // Refresh the data
        }
      } catch (e) {
        if (kDebugMode) developer.log('Error deleting member: $e', name: 'FamilyDetailScreen');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${_translate('errorDeletingMember')}: $e',
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  void _toggleFamilyBlock() async {
    if (_family == null) return;

    final isBlocked = _family!.blocked;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            isBlocked
                ? _translate('unblockConfirmTitle')
                : _translate('blockConfirmTitle'),
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          content: Text(
            isBlocked
                ? _translate('unblockConfirmMessage')
                : _translate('blockConfirmMessage'),
            style: GoogleFonts.poppins(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                _translate('cancel'),
                style: GoogleFonts.poppins(color: Colors.grey.shade700),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: isBlocked ? Colors.green : Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(
                isBlocked
                    ? _translate('unblockFamily')
                    : _translate('blockFamily'),
                style: GoogleFonts.poppins(),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        if (isBlocked) {
          await _databaseService.unblockFamily(_family!.familyId);
        } else {
          await _databaseService.blockFamily(_family!.familyId);
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isBlocked
                    ? _translate('familyUnblockedSuccess')
                    : _translate('familyBlockedSuccess'),
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: Colors.green,
            ),
          );
          _loadFamilyData(); // Refresh the data
        }
      } catch (e) {
        if (kDebugMode) developer.log('Error toggling family block status: $e', name: 'FamilyDetailScreen');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                isBlocked
                    ? '${_translate('errorUnblockingFamily')}: $e'
                    : '${_translate('errorBlockingFamily')}: $e',
                style: GoogleFonts.poppins(),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  String _calculateAge(DateTime? dob) {
    if (dob == null) return _translate('na');

    final today = DateTime.now();
    final age = today.year -
        dob.year -
        ((today.month > dob.month ||
                (today.month == dob.month && today.day >= dob.day))
            ? 0
            : 1);

    return '$age ${_translate('years')}';
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.indigo.shade700;
    final secondaryColor = Colors.deepPurple.shade600;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _family?.headName ?? _translate('familyDetails'),
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          // Language Toggle Button
          Container(
            margin: const EdgeInsets.only(right: 8),
            child: IconButton(
              icon: Text(
                context.watch<LanguageProvider>().isEnglish ? 'ML' : 'EN',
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
          IconButton(
            icon: const Icon(Icons.edit),
            tooltip: _translate('editFamily'),
            onPressed: _family == null ? null : _editFamily,
          ),
          IconButton(
            icon: Icon(
              _family?.blocked == true ? Icons.lock_open : Icons.block,
            ),
            tooltip: _family?.blocked == true
                ? _translate('unblockFamily')
                : _translate('blockFamily'),
            onPressed: _family == null ? null : _toggleFamilyBlock,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: _translate('refresh'),
            onPressed: _loadFamilyData,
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
      floatingActionButton: FloatingActionButton(
        onPressed: _addNewMember,
        backgroundColor: secondaryColor,
        tooltip: _translate('addFamilyMember'),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.person_add, color: Colors.white),
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(
                    color: primaryColor,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _translate('loadingInfo'),
                    style: GoogleFonts.poppins(
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            )
          : _family == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        size: 64,
                        color: Colors.red.shade300,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _translate('familyNotFound'),
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back),
                        label: Text(_translate('goBack')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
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
                      colors: [primaryColor.withValues(alpha: 0.05), Colors.white],
                      stops: const [0.0, 0.4],
                    ),
                  ),
                  child: RefreshIndicator(
                    onRefresh: _loadFamilyData,
                    color: primaryColor,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Family Summary Card
                          Card(
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 26,
                                    backgroundColor:
                                        primaryColor.withValues(alpha: 0.1),
                                    child: Text(
                                      _family!.headName.isNotEmpty
                                          ? _family!.headName[0].toUpperCase()
                                          : '?',
                                      style: TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                _family!.headName,
                                                style: GoogleFonts.poppins(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.grey.shade800,
                                                ),
                                              ),
                                            ),
                                            if (_family!.blocked)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                  vertical: 4,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: Colors.red.shade100,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  border: Border.all(
                                                    color: Colors.red.shade300,
                                                    width: 1,
                                                  ),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.block,
                                                      size: 14,
                                                      color:
                                                          Colors.red.shade600,
                                                    ),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      _translate('blocked'),
                                                      style:
                                                          GoogleFonts.poppins(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color:
                                                            Colors.red.shade600,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                        Text(
                                          'Family ID: ${_family!.familyId} • Total Members: ${_members.length + 1}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 4),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${_translate('address')}: ${_family!.address ?? _translate('notSpecified')}',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 13,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                              Text(
                                                '${_translate('unit')}: ${_family!.unit ?? _translate('notSpecified')}',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 13,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _family!.debt > 0
                                          ? Colors.red.shade50
                                          : Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      NumberFormat.currency(
                                        symbol: '₹',
                                        decimalDigits: 0,
                                      ).format(_family!.debt),
                                      style: GoogleFonts.poppins(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: _family!.debt > 0
                                            ? Colors.red.shade700
                                            : Colors.green.shade700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 20),

                          // Family Members Table
                          Card(
                            elevation: 4,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: DataTable(
                                headingRowColor: WidgetStateProperty.all(
                                  primaryColor.withValues(alpha: 0.1),
                                ),
                                dataRowColor: WidgetStateProperty.all(
                                  Colors.white,
                                ),
                                headingTextStyle: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  color: primaryColor,
                                ),
                                dataTextStyle: GoogleFonts.poppins(
                                  color: Colors.grey.shade800,
                                ),
                                columns: [
                                  DataColumn(
                                    label: Text(_translate('name')),
                                    tooltip: 'Member Name',
                                  ),
                                  DataColumn(
                                    label: Text(_translate('relation')),
                                    tooltip: 'Relationship to Head',
                                  ),
                                  DataColumn(
                                    label: Text(_translate('gender')),
                                    tooltip: 'Gender',
                                  ),
                                  DataColumn(
                                    label: Text(_translate('age')),
                                    tooltip: 'Age in years',
                                  ),
                                  DataColumn(
                                    label: Text(_translate('phone')),
                                    tooltip: 'Contact Number',
                                  ),
                                  DataColumn(
                                    label: Text(_translate('occupation')),
                                    tooltip: 'Job/Work',
                                  ),
                                  DataColumn(
                                    label: Text(_translate('bloodGroup')),
                                    tooltip: 'Blood Group',
                                  ),
                                  DataColumn(
                                    label: Text(_translate('education')),
                                    tooltip: 'Education Level',
                                  ),
                                  DataColumn(
                                    label: Text(_translate('actions')),
                                    tooltip: 'Edit Member',
                                  ),
                                ],
                                rows: [
                                  // Family Head Row
                                  DataRow(
                                    cells: [
                                      DataCell(Text(_family!.headName)),
                                      DataCell(Text(_translate('head'))),
                                      DataCell(Text(_family!.gender ?? 'N/A')),
                                      DataCell(
                                          Text(_calculateAge(_family!.dob))),
                                      DataCell(Text(_family!.contact ?? 'N/A')),
                                      DataCell(Text(_family!.job ?? 'N/A')),
                                      DataCell(
                                          Text(_family!.bloodGroup ?? 'N/A')),
                                      DataCell(
                                          Text(_family!.education ?? 'N/A')),
                                      DataCell(
                                        IconButton(
                                          icon: Icon(Icons.edit,
                                              size: 20, color: primaryColor),
                                          onPressed: _editFamily,
                                          tooltip: _translate('editFamilyHead'),
                                        ),
                                      ),
                                    ],
                                  ),
                                  // Family Members Rows
                                  ..._members.map((member) => DataRow(
                                        cells: [
                                          DataCell(Text(member.memberName)),
                                          DataCell(Text(
                                              member.relation ?? 'Member')),
                                          DataCell(
                                              Text(member.gender ?? 'N/A')),
                                          DataCell(
                                              Text(_calculateAge(member.dob))),
                                          DataCell(
                                              Text(member.contact ?? 'N/A')),
                                          DataCell(Text(member.job ?? 'N/A')),
                                          DataCell(
                                              Text(member.bloodGroup ?? 'N/A')),
                                          DataCell(
                                              Text(member.education ?? 'N/A')),
                                          DataCell(
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                IconButton(
                                                  icon: Icon(Icons.edit,
                                                      size: 20,
                                                      color: primaryColor),
                                                  onPressed: () =>
                                                      _editMember(member),
                                                  tooltip:
                                                      _translate('editMember'),
                                                ),
                                                IconButton(
                                                  icon: Icon(Icons.delete,
                                                      size: 20,
                                                      color:
                                                          Colors.red.shade600),
                                                  onPressed: () =>
                                                      _deleteMember(member),
                                                  tooltip: _translate(
                                                      'deleteMember'),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      )),
                                ],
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
