import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../services/database_service.dart';
import '../utils/keyboard_navigation_helper.dart';
import 'package:intl/intl.dart';
import 'coming_soon_screen.dart';
import 'family_registration_screen.dart';
import 'family_list_screen.dart';
import 'receipt_screen.dart';
import 'settings_screen.dart';
import 'events_screen.dart';
import 'voucher_screen.dart';
import 'account_report_screen.dart';
import 'member_list_screen.dart';
import 'dart:async';
import 'bank_screen.dart';
import '../providers/language_provider.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  String _selectedItem = 'Home';
  final DatabaseService _databaseService = DatabaseService();
  final _keyboardHelper = KeyboardNavigationHelper();

  // Stats variables
  int _totalFamilies = 0;
  int _totalMembers = 0;
  double _pendingPayments = 0.0;
  double _sbiBalance = 0.0;
  double _coopBalance = 0.0;
  double _totalBankBalance = 0.0;
  bool _isLoading = true;

  // Office bearers data
  final Map<String, Map<String, String>> _officeBearers = {
    'President': {
      'name': '',
      'phone': '',
      'address': '',
    },
    'Secretary': {
      'name': '',
      'phone': '',
      'address': '',
    },
    'Vice President': {
      'name': '',
      'phone': '',
      'address': '',
    },
  };

  final _nameControllers = {
    'President': TextEditingController(),
    'Secretary': TextEditingController(),
    'Vice President': TextEditingController(),
  };
  final _phoneControllers = {
    'President': TextEditingController(),
    'Secretary': TextEditingController(),
    'Vice President': TextEditingController(),
  };
  final _addressControllers = {
    'President': TextEditingController(),
    'Secretary': TextEditingController(),
    'Vice President': TextEditingController(),
  };

  // Add subscription for database changes
  StreamSubscription<void>? _dashboardSubscription;

  // Language dictionary - moved to static for better performance
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'Home': 'Home',
      'Dashboard Statistics': 'Dashboard Statistics',
      'Total Families': 'Total Families',
      'Total Members': 'Total Members',
      'Total Family Debts': 'Total Family Debts',
      'Total Bank Balance': 'Total Bank Balance',
      'SBI Balance': 'SBI Balance',
      'Cooperative Balance': 'Cooperative Balance',
      'Office Bearers': 'Office Bearers',
      'President': 'President',
      'Secretary': 'Secretary',
      'Vice President': 'Vice President',
      'Name': 'Name',
      'Phone': 'Phone',
      'Address': 'Address',
      'Not set': 'Not set',
      'Edit': 'Edit',
      'Save': 'Save',
      'Cancel': 'Cancel',
      'Administrator': 'Administrator',
    },
    'ml': {
      'Home': 'ഹോം',
      'Dashboard Statistics': 'ഡാഷ്ബോർഡ് സ്റ്റാറ്റിസ്റ്റിക്സ്',
      'Total Families': 'ആകെ കുടുംബങ്ങൾ',
      'Total Members': 'ആകെ അംഗങ്ങൾ',
      'Total Family Debts': 'ആകെ കുടുംബ കടം',
      'Total Bank Balance': 'ആകെ ബാങ്ക് ബാലൻസ്',
      'SBI Balance': 'എസ്.ബി.ഐ ബാലൻസ്',
      'Cooperative Balance': 'കോഓപ്പറേറ്റിവ് ബാലൻസ്',
      'Office Bearers': 'ഓഫീസ് ബെയറേഴ്സ്',
      'President': 'പ്രസിഡൻ്റ്',
      'Secretary': 'സെക്രട്ടറി',
      'Vice President': 'വൈസ് പ്രസിഡൻ്റ്',
      'Name': 'പേര്',
      'Phone': 'ഫോൺ',
      'Address': 'വിലാസം',
      'Not set': 'സജ്ജീകരിച്ചിട്ടില്ല',
      'Edit': 'എഡിറ്റ്',
      'Save': 'സേവ്',
      'Cancel': 'റദ്ദാക്കുക',
      'Administrator': 'അഡ്മിനിസ്ട്രേറ്റർ',
    },
  };

  // Cached NumberFormat for better performance
  static final _currencyFormatter = NumberFormat.currency(
    symbol: '₹',
    decimalDigits: 0,
    locale: 'en_IN',
  );

  String _translate(String key) {
    // Cache the language to avoid multiple context.watch calls
    final isEnglish = context.read<LanguageProvider>().isEnglish;
    return _translations[isEnglish ? 'en' : 'ml']?[key] ?? key;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Initialize keyboard navigation: 9 menu items + 1 logout button
    _keyboardHelper.initialize(buttonCount: 10);

    // Subscribe to database changes
    _dashboardSubscription =
        _databaseService.notifier.dashboardUpdates.listen((_) {
      // Refresh dashboard when database changes
      _loadDashboardStats();
    });

    _loadDashboardStats();
    _loadOfficeBearers();

    // Initialize controllers with current values
    _updateControllers();
  }

  @override
  void dispose() {
    // Cancel subscription when widget is disposed
    _dashboardSubscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _keyboardHelper.dispose();

    // Dispose controllers
    for (var controller in _nameControllers.values) {
      controller.dispose();
    }
    for (var controller in _phoneControllers.values) {
      controller.dispose();
    }
    for (var controller in _addressControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  // This is called when the app comes back to the foreground
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadDashboardStats();
    }
  }

  void _updateControllers() {
    for (var position in ['President', 'Secretary', 'Vice President']) {
      final data = _officeBearers[position]!;
      _nameControllers[position]?.text = data['name'] ?? '';
      _phoneControllers[position]?.text = data['phone'] ?? '';
      _addressControllers[position]?.text = data['address'] ?? '';
    }
  }

  // Load all dashboard statistics
  Future<void> _loadDashboardStats() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final totalFamilies = await _databaseService.getTotalFamiliesCount();
      final totalMembers = await _databaseService.getTotalMembersCount();
      final pendingPayments = await _databaseService.getPendingPayments();
      final sbiBalance = await _databaseService.getCurrentSBIBalance();
      final coopBalance = await _databaseService.getCurrentCoopBalance();
      final totalBankBalance = await _databaseService.getTotalBankBalance();

      if (mounted) {
        setState(() {
          _totalFamilies = totalFamilies;
          _totalMembers = totalMembers;
          _pendingPayments = pendingPayments;
          _sbiBalance = sbiBalance;
          _coopBalance = coopBalance;
          _totalBankBalance = totalBankBalance;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error loading dashboard stats: $e',
            name: 'DashboardScreen');
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Add this method to load office bearers data from database
  Future<void> _loadOfficeBearers() async {
    try {
      final db = await _databaseService.database;
      final List<Map<String, dynamic>> results =
          await db.query('office_bearers');

      if (mounted) {
        setState(() {
          for (var row in results) {
            final position = row['position'] as String;
            if (_officeBearers.containsKey(position)) {
              _officeBearers[position] = {
                'name': row['name'] as String,
                'phone': row['phone'] as String,
                'address': row['address'] as String,
              };
            }
          }
          _updateControllers();
        });
      }
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error loading office bearers: $e',
            name: 'DashboardScreen');
      }
    }
  }

  // Modify the _saveOfficeBearers method to save to database
  Future<void> _saveOfficeBearers(String position) async {
    try {
      final db = await _databaseService.database;

      // Update the local state
      setState(() {
        _officeBearers[position] = {
          'name': _nameControllers[position]?.text ?? '',
          'phone': _phoneControllers[position]?.text ?? '',
          'address': _addressControllers[position]?.text ?? '',
        };
      });

      // Update the database
      await db.update(
        'office_bearers',
        {
          'name': _nameControllers[position]?.text ?? '',
          'phone': _phoneControllers[position]?.text ?? '',
          'address': _addressControllers[position]?.text ?? '',
          'last_updated': DateTime.now().toIso8601String(),
        },
        where: 'position = ?',
        whereArgs: [position],
      );
    } catch (e) {
      if (kDebugMode) {
        developer.log('Error saving office bearer: $e',
            name: 'DashboardScreen');
      }
      // Show error message to user
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving ${position.toLowerCase()} details: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Modify the _showEditDialog method to handle async save
  void _showEditDialog(String position) {
    // Initialize controllers with current values
    _nameControllers[position]?.text = _officeBearers[position]?['name'] ?? '';
    _phoneControllers[position]?.text =
        _officeBearers[position]?['phone'] ?? '';
    _addressControllers[position]?.text =
        _officeBearers[position]?['address'] ?? '';

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text(
            '${_translate('Edit')} ${_translate(position)} ${_translate('Details')}',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameControllers[position],
                  decoration: InputDecoration(
                    labelText: _translate('Name'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneControllers[position],
                  decoration: InputDecoration(
                    labelText: _translate('Phone'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _addressControllers[position],
                  decoration: InputDecoration(
                    labelText: _translate('Address'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(
                _translate('Cancel'),
                style: GoogleFonts.poppins(
                  color: Colors.grey.shade600,
                ),
              ),
            ),
            ElevatedButton(
              onPressed: () async {
                // Store context reference before async operation
                final navigator = Navigator.of(context);
                final scaffoldMessenger = ScaffoldMessenger.of(context);

                await _saveOfficeBearers(position);
                if (mounted) {
                  navigator.pop();
                  // Show success message
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text('$position details saved successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                _translate('Save'),
                style: GoogleFonts.poppins(
                  color: Colors.white,
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // Format currency values - using cached formatter
  String _formatCurrency(double value) {
    return _currencyFormatter.format(value);
  }

  void _onButtonActivated(int buttonIndex) {
    const menuItems = [
      'Home',
      'Family Registration',
      'Family List',
      'Bank',
      'Receipt/Credit',
      'Events',
      'Voucher',
      'Accounts',
      'Settings',
    ];

    if (buttonIndex < menuItems.length) {
      _navigateToFeature(context, menuItems[buttonIndex]);
    } else if (buttonIndex == 9) {
      // Logout button
      context.read<AuthProvider>().logout();
      Navigator.of(context).pushReplacementNamed('/');
    }
  }

  void _onEscape() {
    // Clear focus or minimize app
    _keyboardHelper.clearFocus();
  }

  void _navigateToFeature(BuildContext context, String title) {
    setState(() {
      _selectedItem = title;
    });

    if (title == 'Home') {
      // If already on home, refresh data
      _loadDashboardStats();
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) {
        switch (title) {
          case 'Family Registration':
            return const FamilyRegistrationScreen();
          case 'Family List':
            return const FamilyListScreen();
          case 'Bank':
            return const BankScreen();
          case 'Receipt/Credit':
            return const ReceiptScreen();
          case 'Settings':
            return const SettingsScreen();
          case 'Events':
            return const EventsScreen();
          case 'Voucher':
            return const VoucherScreen();
          case 'Accounts':
            return const AccountReportScreen();
          case 'Member Profile':
            return const MemberListScreen();
          default:
            return ComingSoonScreen(featureTitle: title);
        }
      }),
    ).then((_) {
      // Refresh data when returning from any screen
      _loadDashboardStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Colors.indigo.shade800;

    // Static menu items for better performance
    const menuItems = [
      {
        'title': 'Home',
        'icon': Icons.dashboard_rounded,
      },
      {
        'title': 'Family Registration',
        'icon': Icons.family_restroom_rounded,
      },
      {
        'title': 'Family List',
        'icon': Icons.list_alt_rounded,
      },
      {
        'title': 'Bank',
        'icon': Icons.account_balance_rounded,
      },
      {
        'title': 'Receipt/Credit',
        'icon': Icons.receipt_long_rounded,
      },
      {
        'title': 'Events',
        'icon': Icons.event_rounded,
      },
      {
        'title': 'Voucher',
        'icon': Icons.card_giftcard_rounded,
      },
      {
        'title': 'Accounts',
        'icon': Icons.account_balance_rounded,
      },
      {
        'title': 'Settings',
        'icon': Icons.settings_rounded,
      },
    ];

    // Menu colors - computed once
    final menuColors = [
      primaryColor,
      Colors.blue.shade700,
      Colors.green.shade600,
      Colors.blue.shade700,
      Colors.purple.shade600,
      Colors.red.shade600,
      Colors.teal.shade600,
      Colors.indigo.shade600,
      Colors.grey.shade700,
    ];

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        toolbarHeight: 80,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.4),
                    blurRadius: 15,
                    spreadRadius: 3,
                  ),
                ],
              ),
              child: Image.asset(
                'assets/images/logo.png',
                height: 40,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.people_alt_rounded,
                  size: 40,
                  color: primaryColor,
                ),
              ),
            ),
            const SizedBox(width: 24),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    'എസ്. എൻ. ഡി. പി. യോഗം',
                    style: GoogleFonts.notoSansMalayalam(
                      fontWeight: FontWeight.w800,
                      fontSize: 28,
                      color: Colors.white,
                      letterSpacing: 1.5,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ബ്രാഞ്ച് നമ്പർ: 1518 • തോട്ടയ്ക്കാട്',
                    style: GoogleFonts.notoSansMalayalam(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                      color: Colors.white.withValues(alpha: 0.95),
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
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
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: Row(
              children: [
                // IconButton(
                //   icon: const Icon(Icons.storage_rounded),
                //   tooltip: 'Database Info',
                //   style: IconButton.styleFrom(
                //     backgroundColor: Colors.white.withValues(alpha: 0.2),
                //     foregroundColor: Colors.white,
                //   ),
                //   onPressed: () {
                //     Navigator.push(
                //       context,
                //       MaterialPageRoute(
                //         builder: (context) => const DatabaseInfoScreen(),
                //       ),
                //     );
                //   },
                // ),
                // const SizedBox(width: 12),
                _keyboardHelper.buildFocusedButton(
                  index: 9,
                  child: IconButton(
                    icon: const Icon(Icons.logout_rounded),
                    tooltip: 'Logout',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      context.read<AuthProvider>().logout();
                      Navigator.of(context).pushReplacementNamed('/');
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: _keyboardHelper.wrapWithKeyboardListener(
        onButtonActivated: _onButtonActivated,
        onEscape: _onEscape,
        child: Column(
          children: [
            // Top gradient banner extension
            Container(
              height: 24,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    primaryColor,
                    primaryColor.withValues(alpha: 0.9),
                  ],
                ),
              ),
            ),
            // Main content with menu
            Expanded(
              child: Row(
                children: [
                  // Left Side Menu
                  Container(
                    width: 280,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          spreadRadius: 0,
                          blurRadius: 12,
                          offset: const Offset(2, 0),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // User profile section
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Colors.indigo.shade50,
                                Colors.indigo.shade100.withValues(alpha: 0.5),
                              ],
                            ),
                            border: Border(
                              bottom: BorderSide(
                                color: Colors.indigo.shade100,
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.indigo.withValues(alpha: 0.2),
                                      blurRadius: 12,
                                      spreadRadius: 0,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                  shape: BoxShape.circle,
                                ),
                                child: CircleAvatar(
                                  radius: 32,
                                  backgroundColor: Colors.white,
                                  child: CircleAvatar(
                                    radius: 30,
                                    backgroundColor: Colors.indigo.shade100,
                                    child: Text(
                                      context
                                              .watch<AuthProvider>()
                                              .currentUser
                                              ?.username
                                              .substring(0, 1)
                                              .toUpperCase() ??
                                          "U",
                                      style: GoogleFonts.poppins(
                                        fontSize: 26,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      context
                                              .watch<AuthProvider>()
                                              .currentUser
                                              ?.username ??
                                          "User",
                                      style: GoogleFonts.poppins(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color:
                                            primaryColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        "അഡ്മിനിസ്ട്രേറ്റർ", //,Administrator
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                          color: primaryColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Menu items
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 12),
                            itemCount: menuItems.length,
                            // Add cacheExtent for better performance
                            cacheExtent: 500,
                            itemBuilder: (context, index) {
                              final item = menuItems[index];
                              final isSelected = _selectedItem == item['title'];

                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: isSelected
                                      ? [
                                          BoxShadow(
                                            color: menuColors[index]
                                                .withValues(alpha: 0.2),
                                            blurRadius: 8,
                                            spreadRadius: 0,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                  gradient: isSelected
                                      ? LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            menuColors[index],
                                            Color.lerp(menuColors[index],
                                                Colors.white, 0.2)!,
                                          ],
                                        )
                                      : null,
                                ),
                                child: _keyboardHelper.buildFocusedButton(
                                  index: index,
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 4,
                                    ),
                                    leading: Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? Colors.white
                                                .withValues(alpha: 0.3)
                                            : menuColors[index]
                                                .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Icon(
                                        item['icon'] as IconData,
                                        color: isSelected
                                            ? Colors.white
                                            : menuColors[index],
                                        size: 22,
                                      ),
                                    ),
                                    title: Text(
                                      item['title'] as String,
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 14,
                                        color: isSelected
                                            ? Colors.white
                                            : Colors.grey.shade800,
                                      ),
                                    ),
                                    onTap: () => _navigateToFeature(
                                        context, item['title'] as String),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    selected: isSelected,
                                    dense: true,
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),

                        // Footer section with version info
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          margin: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.info_outline,
                                size: 16,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Family Manager v1.0",
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Main Content Area
                  Expanded(
                    flex: 4,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Colors.grey.shade100,
                            Colors.grey.shade50,
                          ],
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Stats cards (removing welcome header)
                            Container(
                              padding: const EdgeInsets.all(24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 12,
                                    spreadRadius: 0,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Dashboard Statistics',
                                        style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.grey.shade800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      _buildImprovedStatCard(
                                        'Total Families',
                                        _isLoading
                                            ? '...'
                                            : _totalFamilies.toString(),
                                        Icons.family_restroom_rounded,
                                        Colors.blue.shade600,
                                      ),
                                      const SizedBox(width: 20),
                                      _buildImprovedStatCard(
                                        'Total Members',
                                        _isLoading
                                            ? '...'
                                            : _totalMembers.toString(),
                                        Icons.people_alt_rounded,
                                        Colors.orange.shade600,
                                      ),
                                      const SizedBox(width: 20),
                                      _buildImprovedStatCard(
                                        'Total Family Debts',
                                        _isLoading
                                            ? '...'
                                            : _formatCurrency(_pendingPayments),
                                        Icons.payment_rounded,
                                        Colors.red.shade600,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    children: [
                                      _buildImprovedStatCard(
                                        'Total Bank Balance',
                                        _isLoading
                                            ? '...'
                                            : _formatCurrency(
                                                _totalBankBalance),
                                        Icons.account_balance_rounded,
                                        Colors.indigo.shade600,
                                      ),
                                      const SizedBox(width: 20),
                                      _buildImprovedStatCard(
                                        'SBI Balance',
                                        _isLoading
                                            ? '...'
                                            : _formatCurrency(_sbiBalance),
                                        Icons.account_balance_rounded,
                                        Colors.blue.shade800,
                                      ),
                                      const SizedBox(width: 20),
                                      _buildImprovedStatCard(
                                        'Cooperative Balance',
                                        _isLoading
                                            ? '...'
                                            : _formatCurrency(_coopBalance),
                                        Icons.account_balance_rounded,
                                        Colors.teal.shade600,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 10),

                            // Office Bearers section
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 12,
                                      spreadRadius: 0,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          'Office Bearers',
                                          style: GoogleFonts.poppins(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            color: Colors.grey.shade800,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const Divider(),
                                    const SizedBox(height: 16),
                                    Expanded(
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: _buildOfficeBearerCard(
                                                'President',
                                                Colors.red.shade600),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildOfficeBearerCard(
                                                'Secretary',
                                                Colors.blue.shade600),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildOfficeBearerCard(
                                                'Vice President',
                                                Colors.green.shade600),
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
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImprovedStatCard(
      String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              color.withValues(alpha: 0.05),
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.1),
              blurRadius: 8,
              spreadRadius: 0,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _translate(title),
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    value,
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: color.withValues(alpha: 0.8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOfficeBearerCard(String position, Color color) {
    final data = _officeBearers[position]!;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white,
            color.withValues(alpha: 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.1),
            blurRadius: 8,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.person_rounded,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _translate(position),
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  Icons.edit_rounded,
                  color: color,
                  size: 20,
                ),
                onPressed: () => _showEditDialog(position),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow(_translate('Name'),
                      data['name'] ?? _translate('Not set')),
                  const SizedBox(height: 8),
                  _buildInfoRow(_translate('Phone'),
                      data['phone'] ?? _translate('Not set')),
                  const SizedBox(height: 8),
                  _buildInfoRow(_translate('Address'),
                      data['address'] ?? _translate('Not set')),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            '$label:',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.grey.shade800,
            ),
            overflow: TextOverflow.ellipsis,
            maxLines: 2,
          ),
        ),
      ],
    );
  }
}
