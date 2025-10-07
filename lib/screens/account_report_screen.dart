import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import 'daily_report_screen.dart';
import 'monthly_report_screen.dart';
import 'yearly_report_screen.dart';

class AccountReportScreen extends StatefulWidget {
  const AccountReportScreen({super.key});

  @override
  State<AccountReportScreen> createState() => _AccountReportScreenState();
}

class _AccountReportScreenState extends State<AccountReportScreen> {
  int _selectedIndex = 0;

  // Translations map
  final Map<String, Map<String, String>> _translations = {
    'en': {
      'accountReports': 'Account Reports',
      'daily': 'Daily',
      'monthly': 'Monthly',
      'yearly': 'Yearly',
      'switchToMalayalam': 'Switch to Malayalam',
      'switchToEnglish': 'Switch to English'
    },
    'ml': {
      'accountReports': 'അക്കൗണ്ട് റിപ്പോർട്ടുകൾ',
      'daily': 'ദൈനംദിനം',
      'monthly': 'പ്രതിമാസം',
      'yearly': 'വാർഷികം',
      'switchToMalayalam': 'മലയാളത്തിലേക്ക് മാറുക',
      'switchToEnglish': 'ഇംഗ്ലീഷിലേക്ക് മാറുക'
    }
  };

  // Helper function to get translations
  String _translate(String key) {
    return _translations[
            context.watch<LanguageProvider>().isEnglish ? 'en' : 'ml']?[key] ??
        key;
  }

  final List<String> _tabs = ['Daily', 'Monthly', 'Yearly'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      appBar: AppBar(
        title: Text(
          _translate('accountReports'),
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 22,
            color: Colors.indigo.shade900,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        iconTheme: IconThemeData(color: Colors.indigo.shade900),
        actions: [
          // Language toggle button
          IconButton(
            icon: Text(
              context.watch<LanguageProvider>().isEnglish ? 'ML' : 'EN',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.indigo.shade900,
              ),
            ),
            onPressed: () {
              context.read<LanguageProvider>().toggleLanguage();
            },
            tooltip: context.watch<LanguageProvider>().isEnglish
                ? _translate('switchToMalayalam')
                : _translate('switchToEnglish'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Pill-style tab bar
          Container(
            color: Colors.transparent,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_tabs.length, (index) {
                final isSelected = _selectedIndex == index;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6.0),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedIndex = index;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          vertical: 10, horizontal: 28),
                      decoration: BoxDecoration(
                        color:
                            isSelected ? Colors.indigo.shade700 : Colors.white,
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: Colors.indigo.withValues(alpha: 0.12),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [],
                        border: Border.all(
                          color: isSelected
                              ? Colors.indigo.shade700
                              : Colors.grey.shade300,
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        _translate(_tabs[index].toLowerCase()),
                        style: GoogleFonts.poppins(
                          color: isSelected
                              ? Colors.white
                              : Colors.indigo.shade700,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w500,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          // Content
          Expanded(
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 0),
              padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
              child: Card(
                margin: const EdgeInsets.all(0),
                elevation: 2,
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                  child: Container(
                    color: Colors.white,
                    child: IndexedStack(
                      index: _selectedIndex,
                      children: const [
                        DailyReportScreen(),
                        MonthlyReportScreen(),
                        YearlyReportScreen(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
