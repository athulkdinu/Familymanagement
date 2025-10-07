import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/family.dart';
import '../models/member.dart';
import '../services/database_service.dart';
import '../services/printing/advanced_search_print_service.dart';
import '../utils/keyboard_navigation_helper.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'family_detail_screen.dart';
import 'member_profile_details_screen.dart' as profile_screen;
import 'member_profile_screen.dart';
import 'family_event_list.dart';

class CombinedDataScreen extends StatefulWidget {
  const CombinedDataScreen({super.key});

  @override
  State<CombinedDataScreen> createState() => _CombinedDataScreenState();
}

class _CombinedDataScreenState extends State<CombinedDataScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final _keyboardHelper = KeyboardNavigationHelper();
  bool _isLoading = false;
  bool _isInitialLoad = true;
  List<Family> _families = [];
  List<Member> _members = [];
  static const int _initialLoadLimit = 300;
  bool _hasMoreData = true;
  bool _showAllMembers = true;
  bool _isFilterExpanded = true;

  // Combined data
  List<Map<String, dynamic>> _combinedData = [];
  List<Map<String, dynamic>> _filteredData = [];
  List<Map<String, dynamic>> _displayedData = [];

  // Filter values
  RangeValues _ageRange = const RangeValues(0, 100);
  String? _selectedGender;
  String? _selectedJob;
  String? _selectedBloodGroup;
  String? _selectedEducation;
  String? _selectedUnit;
  String _searchQuery = '';

  // Available filter options
  final List<String> _genderOptions = ['Male', 'Female', 'Other'];
  final List<String> _jobOptions = [];
  final List<String> _bloodGroupOptions = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-'
  ];
  final List<String> _educationOptions = [];
  final List<String> _unitOptions = [
    'കുമാരനാശാൻ കുടുംബയൂണിറ്റ്',
    'ഗുരുകുലം കുടുംബയൂണിറ്റ്',
    'ടി കെ മാധവൻ കുടുംബയൂണിറ്റ്',
    'ഡോക്ടർ പൽപ്പു കുടുംബയൂണിറ്റ്',
    'വയല്‍വാരം കുടുംബയൂണിറ്റ്'
  ];

  @override
  void initState() {
    super.initState();

    // Initialize keyboard navigation: 3 buttons (print, toggle view, load data), 1 text field (search)
    _keyboardHelper.initialize(buttonCount: 3, textFieldCount: 1);

    // No initial data load
  }

  @override
  void dispose() {
    _keyboardHelper.dispose();
    super.dispose();
  }

  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Print button
        if (_displayedData.isNotEmpty) _printResults();
        break;
      case 1: // Toggle view button (show members/heads only)
        setState(() {
          _showAllMembers = !_showAllMembers;
          _combineCataAndApplyFilters();
        });
        break;
      case 2: // Load data button
        if (!_isLoading) _loadData();
        break;
    }
  }

  Future<void> _printResults() async {
    try {
      final searchCriteria = {
        'searchQuery': _searchQuery,
        'ageRange': _ageRange,
        'gender': _selectedGender,
        'bloodGroup': _selectedBloodGroup,
        'job': _selectedJob,
        'education': _selectedEducation,
        'showAllMembers': _showAllMembers,
      };

      final filePath = await generateAdvancedSearchHtml(
        searchResults: _displayedData,
        searchCriteria: searchCriteria,
      );

      await openHtmlInBrowser(filePath);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating print view: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _onTextFieldActivated(int index) {
    switch (index) {
      case 0: // Search field
        // No specific action needed, search is triggered on text change
        break;
    }
  }

  Future<void> _loadData() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _isInitialLoad = false;
    });

    try {
      developer.log('Loading families and members for combined view',
          name: 'CombinedDataScreen');

      // Load families and members
      final families = await _databaseService.getAllFamilies();
      List<Member> allMembers = [];

      // Load members for each family
      for (final family in families) {
        final members =
            await _databaseService.getMembersByFamily(family.familyId);
        allMembers.addAll(members);
      }

      setState(() {
        _families = families;
        _members = allMembers;

        // Extract unique job titles and education for filtering
        final Set<String> jobs = {};
        final Set<String> educations = {};
        for (final family in families) {
          if (family.job != null && family.job!.isNotEmpty) {
            jobs.add(family.job!);
          }
          if (family.education != null && family.education!.isNotEmpty) {
            educations.add(family.education!);
          }
        }
        for (final member in allMembers) {
          if (member.job != null && member.job!.isNotEmpty) {
            jobs.add(member.job!);
          }
          if (member.education != null && member.education!.isNotEmpty) {
            educations.add(member.education!);
          }
        }
        _jobOptions.clear();
        _jobOptions.addAll(jobs.toList()..sort());

        _educationOptions.clear();
        _educationOptions.addAll(educations.toList()..sort());

        // Combine data
        _combineCataAndApplyFilters();

        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode)
        developer.log('Error loading data: $e', name: 'CombinedDataScreen');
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

  void _combineCataAndApplyFilters() {
    _combinedData = [];

    // Add family heads to combined data
    for (final family in _families) {
      _combinedData.add({
        'type': 'head',
        'family_id': family.familyId,
        'name': family.headName,
        'gender': family.gender,
        'job': family.job,
        'contact': family.contact,
        'dob': family.dob,
        'age': _calculateAge(family.dob),
        'relation': 'Head',
        'debt': family.debt,
        'blood_group': family.bloodGroup,
        'education': family.education,
        'unit': family.unit,
      });
    }

    // Add members to combined data only if _showAllMembers is true
    if (_showAllMembers) {
      for (final member in _members) {
        _combinedData.add({
          'type': 'member',
          'family_id': member.familyId,
          'name': member.memberName,
          'gender': member.gender,
          'job': member.job,
          'contact': member.contact,
          'dob': member.dob,
          'age': _calculateAge(member.dob),
          'relation': member.relation,
          'memberId': member.memberId,
          'blood_group': member.bloodGroup,
          'education': member.education,
          'unit':
              _families.firstWhere((f) => f.familyId == member.familyId).unit,
        });
      }
    }

    // Apply filters
    _applyFilters();
  }

  void _applyFilters() {
    _filteredData = _combinedData.where((item) {
      // Age filter
      if (item['age'] != null) {
        final age = item['age'] as int;
        if (age < _ageRange.start || age > _ageRange.end) {
          return false;
        }
      }

      // Gender filter
      if (_selectedGender != null && item['gender'] != _selectedGender) {
        return false;
      }

      // Job filter
      if (_selectedJob != null && item['job'] != _selectedJob) {
        return false;
      }

      // Blood group filter
      if (_selectedBloodGroup != null &&
          item['blood_group'] != _selectedBloodGroup) {
        return false;
      }

      // Education filter
      if (_selectedEducation != null &&
          item['education'] != _selectedEducation) {
        return false;
      }

      // Unit filter
      if (_selectedUnit != null && item['unit'] != _selectedUnit) {
        return false;
      }

      // Search query filter
      if (_searchQuery.isNotEmpty) {
        final query = _searchQuery.toLowerCase();
        return item['name'].toString().toLowerCase().contains(query) ||
            item['family_id'].toString().toLowerCase().contains(query) ||
            (item['job']?.toString().toLowerCase().contains(query) ?? false) ||
            (item['relation']?.toString().toLowerCase().contains(query) ??
                false);
      }

      return true;
    }).toList();

    setState(() {
      _displayedData = _filteredData;
    });
  }

  void _loadMoreData() {
    if (!_hasMoreData) return;

    final currentLength = _displayedData.length;
    final nextBatch =
        _filteredData.skip(currentLength).take(_initialLoadLimit).toList();

    setState(() {
      _displayedData.addAll(nextBatch);
      _hasMoreData = _filteredData.length > _displayedData.length;
    });
  }

  int _calculateAge(DateTime? dob) {
    if (dob == null) return 0;

    final today = DateTime.now();
    final age = today.year -
        dob.year -
        ((today.month > dob.month ||
                (today.month == dob.month && today.day >= dob.day))
            ? 0
            : 1);

    return age;
  }

  void _resetFilters() {
    setState(() {
      _ageRange = const RangeValues(0, 100);
      _selectedGender = null;
      _selectedJob = null;
      _selectedBloodGroup = null;
      _selectedEducation = null;
      _selectedUnit = null;
      _searchQuery = '';
      _showAllMembers = true;
      _isFilterExpanded = true;
      _applyFilters();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Search'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Row(
            children: [
              const Text('All Members'),
              Switch(
                value: _showAllMembers,
                onChanged: (value) {
                  setState(() {
                    _showAllMembers = value;
                    _combineCataAndApplyFilters();
                  });
                },
              ),
            ],
          ),
          if (!_isInitialLoad && _displayedData.isNotEmpty)
            _keyboardHelper.buildFocusedButton(
              index: 0,
              child: IconButton(
                icon: const Icon(Icons.print),
                tooltip: 'Print Results',
                onPressed: () async {
                  try {
                    final searchCriteria = {
                      'searchQuery': _searchQuery,
                      'ageRange': _ageRange,
                      'gender': _selectedGender,
                      'bloodGroup': _selectedBloodGroup,
                      'job': _selectedJob,
                      'education': _selectedEducation,
                      'showAllMembers': _showAllMembers,
                    };

                    final filePath = await generateAdvancedSearchHtml(
                      searchResults: _displayedData,
                      searchCriteria: searchCriteria,
                    );

                    await openHtmlInBrowser(filePath);
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error generating print view: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                },
              ),
            ),
          _keyboardHelper.buildFocusedButton(
            index: 2,
            child: IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh Data',
              onPressed: _loadData,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.filter_alt_off),
            tooltip: 'Reset Filters',
            onPressed: _resetFilters,
          ),
        ],
      ),
      body: _keyboardHelper.wrapWithKeyboardListener(
        onButtonActivated: _onButtonActivated,
        onTextFieldActivated: _onTextFieldActivated,
        onEscape: _onEscape,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.indigo.withValues(alpha: 0.1), Colors.white],
            ),
          ),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: _isFilterExpanded ? null : 60,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      InkWell(
                        onTap: () {
                          setState(() {
                            _isFilterExpanded = !_isFilterExpanded;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          color: Colors.indigo.shade50,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _isFilterExpanded
                                    ? Icons.keyboard_arrow_up
                                    : Icons.keyboard_arrow_down,
                                color: Colors.indigo.shade700,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _isFilterExpanded
                                    ? 'Hide Filters'
                                    : 'Show Filters',
                                style: TextStyle(
                                  color: Colors.indigo.shade700,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_isFilterExpanded) _buildFiltersSection(),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _isInitialLoad
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search,
                              size: 80,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Enter search criteria and click search to view results',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _displayedData.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.search_off,
                                      size: 80,
                                      color: Colors.grey.shade400,
                                    ),
                                    const SizedBox(height: 16),
                                    Text(
                                      'No results match your filters',
                                      style: TextStyle(
                                        fontSize: 18,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton.icon(
                                      onPressed: _resetFilters,
                                      icon: const Icon(Icons.filter_alt_off),
                                      label: const Text('Reset Filters'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.indigo,
                                        foregroundColor: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : NotificationListener<ScrollNotification>(
                                onNotification:
                                    (ScrollNotification scrollInfo) {
                                  if (scrollInfo.metrics.pixels ==
                                      scrollInfo.metrics.maxScrollExtent) {
                                    _loadMoreData();
                                  }
                                  return true;
                                },
                                child: ListView.builder(
                                  padding: const EdgeInsets.all(8),
                                  itemCount: _displayedData.length +
                                      (_hasMoreData ? 1 : 0),
                                  itemBuilder: (context, index) {
                                    if (index == _displayedData.length) {
                                      return const Center(
                                        child: Padding(
                                          padding: EdgeInsets.all(16.0),
                                          child: CircularProgressIndicator(),
                                        ),
                                      );
                                    }

                                    final item = _displayedData[index];
                                    final bool isHead = item['type'] == 'head';

                                    return Card(
                                      elevation: 2,
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 4,
                                        horizontal: 8,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: ListTile(
                                        contentPadding:
                                            const EdgeInsets.all(12),
                                        leading: CircleAvatar(
                                          backgroundColor: isHead
                                              ? Colors.blue.shade100
                                              : Colors.green.shade100,
                                          child: Icon(
                                            item['gender'] == 'Male'
                                                ? Icons.male
                                                : item['gender'] == 'Female'
                                                    ? Icons.female
                                                    : Icons.person,
                                            color: item['gender'] == 'Male'
                                                ? Colors.blue
                                                : item['gender'] == 'Female'
                                                    ? Colors.pink
                                                    : Colors.purple,
                                          ),
                                        ),
                                        title: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item['name'],
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: isHead
                                                    ? Colors.blue.shade100
                                                    : Colors.green.shade100,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                              child: Text(
                                                '${item['relation'] ?? 'Unknown'}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: isHead
                                                      ? Colors.blue.shade800
                                                      : Colors.green.shade800,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        subtitle: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            const SizedBox(height: 4),
                                            Text(
                                                'Family ID: ${item['family_id']}'),
                                            if (item['job'] != null)
                                              Text('Job: ${item['job']}'),
                                            if (item['blood_group'] != null)
                                              Text(
                                                  'Blood Group: ${item['blood_group']}'),
                                            if (item['education'] != null)
                                              Text(
                                                  'Education: ${item['education']}'),
                                            if (item['age'] != null &&
                                                item['age'] > 0)
                                              Text('Age: ${item['age']} years'),
                                            if (item['unit'] != null)
                                              Text('Unit: ${item['unit']}'),
                                            if (item['dob'] != null)
                                              Text(
                                                  'DOB: ${DateFormat('dd/MM/yyyy').format(item['dob'])}'),
                                            if (isHead && item['debt'] != null)
                                              Text(
                                                'Debt: ${NumberFormat.currency(
                                                  symbol: '₹',
                                                  decimalDigits: 2,
                                                ).format(item['debt'])}',
                                                style: TextStyle(
                                                  color:
                                                      (item['debt'] as double) >
                                                              0
                                                          ? Colors.red
                                                          : Colors.green,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            const SizedBox(height: 12),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: ElevatedButton.icon(
                                                    onPressed: () {
                                                      Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                          builder: (context) =>
                                                              FamilyDetailScreen(
                                                            familyId: item[
                                                                'family_id'],
                                                          ),
                                                        ),
                                                      );
                                                    },
                                                    icon: const Icon(
                                                        Icons.people),
                                                    label: const Text(
                                                        'Family Details'),
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      backgroundColor:
                                                          Colors.indigo,
                                                      foregroundColor:
                                                          Colors.white,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 4),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: ElevatedButton.icon(
                                                    onPressed: () async {
                                                      try {
                                                        final databaseService =
                                                            DatabaseService();
                                                        final family =
                                                            await databaseService
                                                                .getFamily(item[
                                                                    'family_id']);
                                                        if (mounted &&
                                                            family != null) {
                                                          Navigator.push(
                                                            context,
                                                            MaterialPageRoute(
                                                              builder: (context) =>
                                                                  MemberProfileScreen(
                                                                family: family,
                                                              ),
                                                            ),
                                                          );
                                                        }
                                                      } catch (e) {
                                                        if (mounted) {
                                                          ScaffoldMessenger.of(
                                                                  context)
                                                              .showSnackBar(
                                                            SnackBar(
                                                              content: Text(
                                                                  'Error loading family data: $e'),
                                                              backgroundColor:
                                                                  Colors.red,
                                                            ),
                                                          );
                                                        }
                                                      }
                                                    },
                                                    icon: const Icon(
                                                        Icons.receipt_long),
                                                    label: const Text(
                                                        'Transactions'),
                                                    style: ElevatedButton
                                                        .styleFrom(
                                                      backgroundColor:
                                                          Colors.indigo,
                                                      foregroundColor:
                                                          Colors.white,
                                                      shape:
                                                          RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 4),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                if (isHead)
                                                  Expanded(
                                                    child: ElevatedButton.icon(
                                                      onPressed: () {
                                                        Navigator.push(
                                                          context,
                                                          MaterialPageRoute(
                                                            builder: (context) =>
                                                                FamilyEventList(
                                                              familyId: item[
                                                                  'family_id'],
                                                              headName:
                                                                  item['name'],
                                                            ),
                                                          ),
                                                        );
                                                      },
                                                      icon: const Icon(
                                                          Icons.event),
                                                      label: const Text(
                                                          'Family Events'),
                                                      style: ElevatedButton
                                                          .styleFrom(
                                                        backgroundColor:
                                                            Colors.indigo,
                                                        foregroundColor:
                                                            Colors.white,
                                                        shape:
                                                            RoundedRectangleBorder(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(8),
                                                        ),
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 4),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        isThreeLine: true,
                                      ),
                                    );
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFiltersSection() {
    return Card(
      margin: const EdgeInsets.all(8),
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
                Icon(
                  Icons.filter_alt,
                  color: Colors.indigo.shade700,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Filters',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.indigo.shade800,
                  ),
                ),
                const Spacer(),
                if (!_isInitialLoad)
                  Text(
                    '${_displayedData.length} results',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                    ),
                  ),
              ],
            ),
            const Divider(),
            Focus(
              focusNode: _keyboardHelper.getTextFieldFocusNode(0),
              child: Builder(
                builder: (context) {
                  final isFocused = Focus.of(context).hasFocus;
                  return Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: isFocused
                          ? Border.all(color: Colors.blue.shade500, width: 2)
                          : null,
                    ),
                    child: TextField(
                      decoration: InputDecoration(
                        labelText: 'Search',
                        hintText: 'Search by name, ID, job...',
                        prefixIcon: const Icon(Icons.search),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onChanged: (value) {
                        setState(() {
                          _searchQuery = value;
                        });
                      },
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Age: ${_ageRange.start.round()} - ${_ageRange.end.round()} years',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            RangeSlider(
              values: _ageRange,
              min: 0,
              max: 100,
              divisions: 100,
              labels: RangeLabels(
                '${_ageRange.start.round()}',
                '${_ageRange.end.round()}',
              ),
              onChanged: (values) {
                setState(() {
                  _ageRange = values;
                });
              },
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Gender',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                    ),
                    value: _selectedGender,
                    hint: const Text('Any Gender'),
                    onChanged: (value) {
                      setState(() {
                        _selectedGender = value;
                      });
                    },
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Any Gender'),
                      ),
                      ..._genderOptions.map((gender) {
                        return DropdownMenuItem<String>(
                          value: gender,
                          child: Text(gender),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Blood Group',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                    ),
                    value: _selectedBloodGroup,
                    hint: const Text('Any Blood Group'),
                    onChanged: (value) {
                      setState(() {
                        _selectedBloodGroup = value;
                      });
                    },
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Any Blood Group'),
                      ),
                      ..._bloodGroupOptions.map((bloodGroup) {
                        return DropdownMenuItem<String>(
                          value: bloodGroup,
                          child: Text(bloodGroup),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Job',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                    ),
                    value: _selectedJob,
                    hint: const Text('Any Job'),
                    onChanged: (value) {
                      setState(() {
                        _selectedJob = value;
                      });
                    },
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Any Job'),
                      ),
                      ..._jobOptions.map((job) {
                        return DropdownMenuItem<String>(
                          value: job,
                          child: Text(job),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    decoration: InputDecoration(
                      labelText: 'Education',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                    ),
                    value: _selectedEducation,
                    hint: const Text('Any Education'),
                    onChanged: (value) {
                      setState(() {
                        _selectedEducation = value;
                      });
                    },
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('Any Education'),
                      ),
                      ..._educationOptions.map((education) {
                        return DropdownMenuItem<String>(
                          value: education,
                          child: Text(education),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedUnit,
              decoration: const InputDecoration(
                labelText: 'Unit',
                border: OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('All Units'),
                ),
                ..._unitOptions.map((unit) {
                  return DropdownMenuItem<String>(
                    value: unit,
                    child: Text(unit),
                  );
                }),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedUnit = value;
                  _applyFilters();
                });
              },
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _loadData,
                icon: const Icon(Icons.search),
                label: const Text('Search'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onEscape() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }
}
