import 'package:flutter/material.dart';

import 'package:intl/intl.dart';
import 'dart:math';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../utils/keyboard_navigation_helper.dart';
import '../providers/language_provider.dart';
import 'family_detail_screen.dart';
import 'combined_data_screen.dart';
import 'member_profile_details_screen.dart' as profile_screen;
import '../services/printing/family_list_print_service.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'member_profile_screen.dart';
import 'package:google_fonts/google_fonts.dart';
import 'family_event_list.dart';

class FamilyListScreen extends StatefulWidget {
  const FamilyListScreen({super.key});

  @override
  State<FamilyListScreen> createState() => _FamilyListScreenState();
}

class _FamilyListScreenState extends State<FamilyListScreen>
    with SingleTickerProviderStateMixin {
  final DatabaseService _databaseService = DatabaseService();
  final _keyboardHelper = KeyboardNavigationHelper();
  bool _isLoading = true;
  List<Family> _families = [];
  String _searchQuery = '';
  late AnimationController _animationController;

  // Translations map made static const for better performance
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'familyList': 'Family List',
      'printFamilyList': 'Print Family List',
      'advancedFilters': 'Advanced Filters',
      'refresh': 'Refresh',
      'goToDashboard': 'Go to Dashboard',
      'searchFamilies': 'Search Families',
      'searchByIdOrName': 'Search by ID or name',
      'families': 'Families',
      'searchResults': 'Search Results',
      'loadingFamilies': 'Loading families...',
      'noFamiliesFound': 'No families found',
      'tryDifferentSearch':
          'Try a different search term or clear the search to see all families',
      'familyDetails': 'Family Details',
      'accountDetails': 'Account Details',
      'transactions': 'Transactions',
      'id': 'ID',
      'unit': 'Unit',
      'familyEvents': 'Family Events',
    },
    'ml': {
      'familyList': 'കുടുംബ ലിസ്റ്റ്',
      'printFamilyList': 'കുടുംബ ലിസ്റ്റ് പ്രിന്റ് ചെയ്യുക',
      'advancedFilters': 'വിപുലമായ ഫിൽട്ടറുകൾ',
      'refresh': 'പുതുക്കുക',
      'goToDashboard': 'ഡാഷ്ബോർഡിലേക്ക് പോകുക',
      'searchFamilies': 'കുടുംബങ്ങൾ തിരയുക',
      'searchByIdOrName': 'ഐഡി അല്ലെങ്കിൽ പേര് ഉപയോഗിച്ച് തിരയുക',
      'families': 'കുടുംബങ്ങൾ',
      'searchResults': 'തിരച്ചിൽ ഫലങ്ങൾ',
      'loadingFamilies': 'കുടുംബങ്ങൾ ലോഡ് ചെയ്യുന്നു...',
      'noFamiliesFound': 'കുടുംബങ്ങളൊന്നും കണ്ടെത്തിയില്ല',
      'tryDifferentSearch':
          'മറ്റൊരു തിരച്ചിൽ പദം ഉപയോഗിക്കുക അല്ലെങ്കിൽ എല്ലാ കുടുംബങ്ങളും കാണാൻ തിരച്ചിൽ മായ്ക്കുക',
      'familyDetails': 'കുടുംബ വിവരങ്ങൾ',
      'accountDetails': 'അക്കൗണ്ട് വിവരങ്ങൾ',
      'transactions': 'ഇടപാടുകൾ',
      'id': 'ഐഡി',
      'unit': 'യൂണിറ്റ്',
      'familyEvents': 'കുടുംബ ഇവന്റുകൾ',
    },
  };

  // Helper function to get translations
  String _translate(String key) {
    return _translations[
            Provider.of<LanguageProvider>(context, listen: false).isEnglish
                ? 'en'
                : 'ml']?[key] ??
        key;
  }

  @override
  void initState() {
    super.initState();

    // Initialize keyboard navigation: 4 buttons (Print, Filter, Refresh, Add Family)
    _keyboardHelper.initialize(buttonCount: 4, textFieldCount: 0);

    _animationController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _loadFamilies();
  }

  @override
  void dispose() {
    _keyboardHelper.dispose();
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _loadFamilies() async {
    setState(() {
      _isLoading = true;
    });

    try {
      _animationController.reset();
      final families = await _databaseService.getAllFamilies();

      setState(() {
        _families = families;
        _isLoading = false;
      });

      // Add staggered animation for list items
      _animationController.forward();
    } catch (e) {
      // Error loading families: $e
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading families: $e'),
            backgroundColor: Colors.red.shade800,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  List<Family> get _filteredFamilies {
    if (_searchQuery.isEmpty) {
      return _families;
    }

    final query = _searchQuery.toLowerCase();
    return _families.where((family) {
      return family.familyId.toLowerCase().contains(query) ||
          family.headName.toLowerCase().contains(query);
    }).toList();
  }

  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Print button
        _printFamilyList();
        break;
      case 1: // Filter button - navigate to combined data screen
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const CombinedDataScreen(),
          ),
        );
        break;
      case 2: // Refresh button
        _loadFamilies();
        break;
      case 3: // Add Family button (if FloatingActionButton)
        Navigator.pushNamed(context, '/family-registration');
        break;
    }
  }

  void _onEscape() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.indigo.shade700;
    final secondaryColor = Colors.deepPurple.shade600;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _translate('familyList'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(16),
          ),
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
          _keyboardHelper.buildFocusedButton(
            index: 0,
            child: IconButton(
              icon: const Icon(Icons.print),
              tooltip: _translate('printFamilyList'),
              onPressed: _printFamilyList,
            ),
          ),
          _keyboardHelper.buildFocusedButton(
            index: 1,
            child: IconButton(
              icon: const Icon(Icons.filter_list_rounded),
              tooltip: _translate('advancedFilters'),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const CombinedDataScreen(),
                  ),
                );
              },
            ),
          ),
          _keyboardHelper.buildFocusedButton(
            index: 2,
            child: IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: _translate('refresh'),
              onPressed: _loadFamilies,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: _translate('goToDashboard'),
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _keyboardHelper.wrapWithKeyboardListener(
        onButtonActivated: _onButtonActivated,
        onTextFieldActivated: (int index) {
          // No text fields to handle activation
        },
        onEscape: _onEscape,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [primaryColor.withValues(alpha: 0.05), Colors.white],
              stops: const [0.0, 0.4],
            ),
          ),
          child: Column(
            children: [
              // Search Field with shadow
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 24.0, 16.0, 8.0),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: TextField(
                    decoration: InputDecoration(
                      labelText: _translate('searchFamilies'),
                      hintText: _translate('searchByIdOrName'),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: primaryColor.withValues(alpha: 0.7),
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.clear_rounded,
                                color: Colors.grey.shade600,
                              ),
                              onPressed: () {
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: primaryColor, width: 1),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 16.0,
                        horizontal: 20.0,
                      ),
                      floatingLabelBehavior: FloatingLabelBehavior.never,
                    ),
                    style: TextStyle(
                      fontSize: 15,
                      color: Colors.grey.shade800,
                    ),
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  ),
                ),
              ),

              // Stats with cleaner design
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: secondaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.groups_rounded,
                              color: secondaryColor,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _translate('families'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              Text(
                                _isLoading ? '...' : '${_families.length}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(
                              Icons.person_search_rounded,
                              color: primaryColor,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _translate('searchResults'),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              Text(
                                _isLoading
                                    ? '...'
                                    : '${_filteredFamilies.length}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey.shade900,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Families list
              Expanded(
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
                              _translate('loadingFamilies'),
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      )
                    : _filteredFamilies.isEmpty
                        ? Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.search_off_rounded,
                                size: 60,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _translate('noFamiliesFound'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                              if (_searchQuery.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 8.0,
                                    left: 32.0,
                                    right: 32.0,
                                  ),
                                  child: Text(
                                    _translate('tryDifferentSearch'),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : RefreshIndicator(
                            onRefresh: _loadFamilies,
                            color: primaryColor,
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredFamilies.length,
                              itemBuilder: (context, index) {
                                final family = _filteredFamilies[index];
                                // Use staggered animation for smooth loading
                                final animation = Tween<double>(
                                  begin: 0.0,
                                  end: 1.0,
                                ).animate(
                                  CurvedAnimation(
                                    parent: _animationController,
                                    curve: Interval(
                                      (1 / _filteredFamilies.length) * index,
                                      min(
                                        (1 / _filteredFamilies.length) *
                                            (index + 1),
                                        1.0,
                                      ),
                                      curve: Curves.easeOut,
                                    ),
                                  ),
                                );

                                return FadeTransition(
                                  opacity: animation,
                                  child: SlideTransition(
                                    position: Tween<Offset>(
                                      begin: const Offset(0, 0.1),
                                      end: Offset.zero,
                                    ).animate(animation),
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 12.0),
                                      child: Card(
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                        elevation: 3,
                                        shadowColor:
                                            Colors.black.withValues(alpha: 0.1),
                                        child: Padding(
                                          padding: const EdgeInsets.all(16.0),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // Avatar with first letter
                                              CircleAvatar(
                                                radius: 24,
                                                backgroundColor: primaryColor
                                                    .withValues(alpha: 0.1),
                                                child: Text(
                                                  family.headName.isNotEmpty
                                                      ? family.headName[0]
                                                          .toUpperCase()
                                                      : '?',
                                                  style: TextStyle(
                                                    fontSize: 20,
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
                                                            family.headName,
                                                            style: TextStyle(
                                                              fontSize: 16,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              color: Colors.grey
                                                                  .shade800,
                                                            ),
                                                          ),
                                                        ),
                                                        Row(
                                                          children: [
                                                            if (family.blocked)
                                                              Container(
                                                                margin:
                                                                    const EdgeInsets
                                                                        .only(
                                                                        right:
                                                                            8),
                                                                padding:
                                                                    const EdgeInsets
                                                                        .symmetric(
                                                                  horizontal: 8,
                                                                  vertical: 3,
                                                                ),
                                                                decoration:
                                                                    BoxDecoration(
                                                                  color: Colors
                                                                      .red
                                                                      .shade100,
                                                                  borderRadius:
                                                                      BorderRadius
                                                                          .circular(
                                                                              12),
                                                                  border: Border
                                                                      .all(
                                                                    color: Colors
                                                                        .red
                                                                        .shade300,
                                                                    width: 1,
                                                                  ),
                                                                ),
                                                                child: Row(
                                                                  mainAxisSize:
                                                                      MainAxisSize
                                                                          .min,
                                                                  children: [
                                                                    Icon(
                                                                      Icons
                                                                          .block,
                                                                      size: 12,
                                                                      color: Colors
                                                                          .red
                                                                          .shade600,
                                                                    ),
                                                                    const SizedBox(
                                                                        width:
                                                                            3),
                                                                    Text(
                                                                      Provider.of<LanguageProvider>(context, listen: false)
                                                                              .isEnglish
                                                                          ? 'BLOCKED'
                                                                          : 'ബ്ലോക്ക്',
                                                                      style:
                                                                          TextStyle(
                                                                        fontSize:
                                                                            10,
                                                                        fontWeight:
                                                                            FontWeight.bold,
                                                                        color: Colors
                                                                            .red
                                                                            .shade600,
                                                                      ),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                horizontal: 10,
                                                                vertical: 4,
                                                              ),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: family
                                                                            .debt >
                                                                        0
                                                                    ? Colors.red
                                                                        .shade50
                                                                    : Colors
                                                                        .green
                                                                        .shade50,
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            20),
                                                              ),
                                                              child: Text(
                                                                NumberFormat
                                                                    .currency(
                                                                  symbol: '₹',
                                                                  decimalDigits:
                                                                      0,
                                                                ).format(family
                                                                    .debt),
                                                                style:
                                                                    TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                  color: family
                                                                              .debt >
                                                                          0
                                                                      ? Colors
                                                                          .red
                                                                          .shade700
                                                                      : Colors
                                                                          .green
                                                                          .shade700,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      'ID: ${family.familyId}',
                                                      style: TextStyle(
                                                        fontSize: 13,
                                                        color: Colors
                                                            .grey.shade500,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Wrap(
                                                      spacing: 8,
                                                      runSpacing: 8,
                                                      children: [
                                                        if (family.contact !=
                                                            null)
                                                          _buildInfoChip(
                                                            Icons.phone,
                                                            family.contact!,
                                                            secondaryColor,
                                                          ),
                                                        if (family.address !=
                                                            null)
                                                          _buildInfoChip(
                                                            Icons.location_on,
                                                            family.address!,
                                                            secondaryColor,
                                                          ),
                                                        if (family.unit != null)
                                                          _buildInfoChip(
                                                            Icons.ac_unit_sharp,
                                                            family.unit!,
                                                            secondaryColor,
                                                          ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 12),
                                                    Row(
                                                      children: [
                                                        Expanded(
                                                          child: ElevatedButton
                                                              .icon(
                                                            onPressed: () {
                                                              Navigator.push(
                                                                context,
                                                                MaterialPageRoute(
                                                                  builder:
                                                                      (context) =>
                                                                          FamilyDetailScreen(
                                                                    familyId: family
                                                                        .familyId,
                                                                  ),
                                                                ),
                                                              ).then((_) {
                                                                _loadFamilies();
                                                              });
                                                            },
                                                            icon: const Icon(
                                                                Icons.people),
                                                            label: Text(_translate(
                                                                'familyDetails')),
                                                            style:
                                                                ElevatedButton
                                                                    .styleFrom(
                                                              backgroundColor:
                                                                  primaryColor,
                                                              foregroundColor:
                                                                  Colors.white,
                                                              shape:
                                                                  RoundedRectangleBorder(
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            8),
                                                              ),
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          4),
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Expanded(
                                                          child: ElevatedButton
                                                              .icon(
                                                            onPressed: () {
                                                              Navigator.push(
                                                                context,
                                                                MaterialPageRoute(
                                                                  builder:
                                                                      (context) =>
                                                                          MemberProfileScreen(
                                                                    family:
                                                                        family,
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                            icon: const Icon(Icons
                                                                .receipt_long),
                                                            label: Text(_translate(
                                                                'transactions')),
                                                            style:
                                                                ElevatedButton
                                                                    .styleFrom(
                                                              backgroundColor:
                                                                  primaryColor,
                                                              foregroundColor:
                                                                  Colors.white,
                                                              shape:
                                                                  RoundedRectangleBorder(
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            8),
                                                              ),
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          4),
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Expanded(
                                                          child: ElevatedButton
                                                              .icon(
                                                            onPressed: () {
                                                              Navigator.push(
                                                                context,
                                                                MaterialPageRoute(
                                                                  builder:
                                                                      (context) =>
                                                                          FamilyEventList(
                                                                    familyId: family
                                                                        .familyId,
                                                                    headName: family
                                                                        .headName,
                                                                  ),
                                                                ),
                                                              );
                                                            },
                                                            icon: const Icon(
                                                                Icons.event),
                                                            label: Text(_translate(
                                                                'familyEvents')),
                                                            style:
                                                                ElevatedButton
                                                                    .styleFrom(
                                                              backgroundColor:
                                                                  primaryColor,
                                                              foregroundColor:
                                                                  Colors.white,
                                                              shape:
                                                                  RoundedRectangleBorder(
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            8),
                                                              ),
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          4),
                                                            ),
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
                                      ),
                                    ),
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

  Widget _buildInfoChip(IconData icon, String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  // Print family list
  Future<void> _printFamilyList() async {
    if (_families.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No families to print')),
        );
      }
      return;
    }

    try {
      final rows = _families
          .map((family) => [
                family.familyId.toString(),
                family.headName,
                family.address ?? 'N/A',
                family.contact ?? 'N/A',
                NumberFormat.currency(symbol: '₹', decimalDigits: 0)
                    .format(family.debt),
              ])
          .toList();

      final filePath = await generateFamilyListHtml(rows: rows);
      await openHtmlInBrowser(filePath);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error generating report: $e')),
        );
      }
    }
  }
}

class _PrintPreview extends StatefulWidget {
  final String html;

  const _PrintPreview({required this.html});

  @override
  State<_PrintPreview> createState() => _PrintPreviewState();
}

class _PrintPreviewState extends State<_PrintPreview> {
  late WebViewController controller;

  @override
  void initState() {
    super.initState();
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            // Inject print-specific CSS after page load
            controller.runJavaScript('''
              const style = document.createElement('style');
              style.textContent = `
                @media print {
                  body { margin: 0; }
                  table { page-break-inside: auto; }
                  tr { page-break-inside: avoid; page-break-after: auto; }
                  thead { display: table-header-group; }
                  tfoot { display: table-footer-group; }
                }
              `;
              document.head.appendChild(style);
            ''');
          },
        ),
      )
      ..loadHtmlString(widget.html);
  }

  @override
  Widget build(BuildContext context) {
    return WebViewWidget(controller: controller);
  }
}
