import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../models/models.dart';
import '../utils/keyboard_navigation_helper.dart';
import 'member_profile_screen.dart';
import '../providers/language_provider.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class MemberListScreen extends StatefulWidget {
  const MemberListScreen({super.key});

  @override
  State<MemberListScreen> createState() => _MemberListScreenState();
}

class _MemberListScreenState extends State<MemberListScreen> {
  final DatabaseService _databaseService = DatabaseService();
  final _keyboardHelper = KeyboardNavigationHelper();
  List<Family> _families = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  // Translations map
  final Map<String, Map<String, String>> _translations = {
    'en': {
      'memberProfile': 'Member Profile',
      'searchHint': 'Search by name, ID, or address',
      'noFamilies': 'No families found',
      'noMatch': 'No families match your search',
      'viewProfile': 'View Profile',
    },
    'ml': {
      'memberProfile': 'പേരേട്',
      'searchHint': 'പേര്, ഐഡി അല്ലെങ്കിൽ വിലാസം പ്രകാരം തിരയുക',
      'noFamilies': 'കുടുംബങ്ങളൊന്നും കണ്ടെത്തിയില്ല',
      'noMatch': 'നിങ്ങളുടെ തിരയലുമായി പൊരുത്തപ്പെടുന്ന കുടുംബങ്ങളൊന്നുമില്ല',
      'viewProfile': 'പ്രൊഫൈൽ കാണുക',
    }
  };

  // Helper function to get translations
  String _translate(String key) {
    final languageProvider =
        Provider.of<LanguageProvider>(context, listen: false);
    return _translations[languageProvider.isEnglish ? 'en' : 'ml']?[key] ?? key;
  }

  @override
  void initState() {
    super.initState();

    // Initialize keyboard navigation: 1 button (language toggle)
    _keyboardHelper.initialize(buttonCount: 1, textFieldCount: 0);

    _loadFamilies();
  }

  Future<void> _loadFamilies() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final allFamilies = await _databaseService.getAllFamilies();
      setState(() {
        _families = allFamilies;
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode) developer.log('Error loading families: $e', name: 'MemberListScreen');
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading families: $e'),
            backgroundColor: Colors.red,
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
      return family.headName.toLowerCase().contains(query) ||
          family.familyId.toLowerCase().contains(query) ||
          (family.address?.toLowerCase().contains(query) ?? false);
    }).toList();
  }

  @override
  void dispose() {
    _keyboardHelper.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onButtonActivated(int buttonIndex) {
    switch (buttonIndex) {
      case 0: // Language toggle button
        context.read<LanguageProvider>().toggleLanguage();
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
    final primaryColor = Colors.indigo.shade800;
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
          _keyboardHelper.buildFocusedButton(
            index: 0,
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
        ],
      ),
      body: _keyboardHelper.wrapWithKeyboardListener(
        onButtonActivated: _onButtonActivated,
        onTextFieldActivated: (int index) {
          // No text fields to handle activation
        },
        onEscape: _onEscape,
        child: Column(
          children: [
            // Search bar
            Container(
              padding: const EdgeInsets.all(16),
              color: primaryColor.withValues(alpha: 0.05),
              child: TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: _translate('searchHint'),
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  fillColor: Colors.white,
                  filled: true,
                ),
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
            ),

            // Families list
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _filteredFamilies.isEmpty
                      ? Center(
                          child: Text(
                            _searchQuery.isEmpty
                                ? _translate('noFamilies')
                                : _translate('noMatch'),
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              color: Colors.grey[600],
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _filteredFamilies.length,
                          padding: const EdgeInsets.all(16),
                          itemBuilder: (context, index) {
                            final family = _filteredFamilies[index];
                            return Card(
                              margin: const EdgeInsets.only(bottom: 16),
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => MemberProfileScreen(
                                        family: family,
                                      ),
                                    ),
                                  );
                                },
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Expanded(
                                            child: Text(
                                              family.headName,
                                              style: GoogleFonts.poppins(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: primaryColor,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: primaryColor,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              'ID: ${family.familyId}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: Colors.white,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 8),
                                      if (family.address != null &&
                                          family.address!.isNotEmpty)
                                        Text(
                                          'Address: ${family.address}',
                                          style: GoogleFonts.poppins(
                                            fontSize: 14,
                                            color: Colors.grey[600],
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          ElevatedButton.icon(
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      MemberProfileScreen(
                                                    family: family,
                                                  ),
                                                ),
                                              );
                                            },
                                            icon: const Icon(Icons.receipt_long,
                                                size: 16),
                                            label:
                                                Text(_translate('viewProfile')),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: primaryColor,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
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
