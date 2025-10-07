import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/language_provider.dart';
import '../services/printing/member_transaction_print_service.dart';

// Translations map moved to top-level for accessibility across widgets
const Map<String, Map<String, String>> _translations = {
  'en': {
    'searchFamilies': 'Search Families',
    'enterSearch': 'Enter family name, ID or address',
    'loadingFamilies': 'Loading families...',
    'noFamiliesFound': 'No families found',
    'tryDifferentSearch': 'Try a different search term',
    'financialSummary': 'Financial Summary',
    'totalPaid': 'Total Paid',
    'familyDebt': 'Family Debt',
    'familyMembers': 'Family Members',
    'noMembers': 'No family members recorded',
    'paidEvents': 'Paid Events',
    'unpaidEvents': 'Unpaid Events',
    'noPaidEvents': 'No paid events',
    'noUnpaidEvents': 'No unpaid events',
    'remaining': 'Remaining',
    'name': 'Name',
    'relation': 'Relation',
    'gender': 'Gender',
    'contact': 'Contact',
    'job': 'Job',
    'previousDebt': 'Previous Debt',
  },
  'ml': {
    'searchFamilies': 'കുടുംബങ്ങൾ തിരയുക',
    'enterSearch': 'കുടുംബത്തിന്റെ പേര്, ഐഡി അല്ലെങ്കിൽ വിലാസം നൽകുക',
    'loadingFamilies': 'കുടുംബങ്ങൾ ലോഡ് ചെയ്യുന്നു...',
    'noFamiliesFound': 'കുടുംബങ്ങളൊന്നും കണ്ടെത്തിയില്ല',
    'tryDifferentSearch': 'വ്യത്യസ്ത തിരയൽ പദം ശ്രമിക്കുക',
    'financialSummary': 'ധനകാര്യ സംഗ്രഹം',
    'totalPaid': 'ആകെ നൽകി',
    'familyDebt': 'കുടുംബ കടം',
    'familyMembers': 'കുടുംബ അംഗങ്ങൾ',
    'noMembers': 'കുടുംബ അംഗങ്ങളൊന്നും രേഖപ്പെടുത്തിയിട്ടില്ല',
    'paidEvents': 'നൽകിയ ഇവന്റുകൾ',
    'unpaidEvents': 'നൽകാത്ത ഇവന്റുകൾ',
    'noPaidEvents': 'നൽകിയ ഇവന്റുകളൊന്നുമില്ല',
    'noUnpaidEvents': 'നൽകാത്ത ഇവന്റുകളൊന്നുമില്ല',
    'remaining': 'ബാക്കി',
    'name': 'പേര്',
    'relation': 'ബന്ധം',
    'gender': 'ലിംഗം',
    'contact': 'ബന്ധപ്പെടാനുള്ള നമ്പർ',
    'job': 'ജോലി',
    'previousDebt': 'കുടിശ്ശിക',
  }
};

class MemberProfileDetailsScreen extends StatefulWidget {
  final String? familyId;

  const MemberProfileDetailsScreen({super.key, this.familyId});

  @override
  State<MemberProfileDetailsScreen> createState() =>
      _MemberProfileDetailsScreenState();
}

class _MemberProfileDetailsScreenState
    extends State<MemberProfileDetailsScreen> {
  final DatabaseService _databaseService = DatabaseService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _familiesData = [];
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  // Helper function to get translations
  String _translate(String key) {
    final languageProvider =
        Provider.of<LanguageProvider>(context, listen: false);
    return _translations[languageProvider.isEnglish ? 'en' : 'ml']?[key] ?? key;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final db = await _databaseService.database;

      // Debug: Check if events table has data
      final allEvents = await db.query('events', limit: 5);
      print('Sample events from database: $allEvents');

      // Get families based on whether familyId was provided
      List<Map<String, dynamic>> families = [];
      if (widget.familyId != null) {
        // If familyId is provided, only get that family
        families = await db.query(
          'family',
          where: 'family_id = ?',
          whereArgs: [widget.familyId],
        );
      } else {
        // Otherwise, get all families
        families = await db.query('family');
      }

      List<Map<String, dynamic>> familiesData = [];

      // For each family, get aggregated data
      for (var family in families) {
        final String familyId = family['family_id'];

        // Get all paid events for this family with event dates
        final List<Map<String, dynamic>> paidEvents = await db.rawQuery('''
          SELECT mr.*, e.event_date, e.event_name as event_name_from_events
          FROM member_receipts mr
          LEFT JOIN events e ON mr.event_id = e.event_id
          WHERE mr.family_id = ?
          ORDER BY e.event_date DESC
        ''', [familyId]);

        // Debug: Print paid events to see what we're getting
        print('Paid events for family $familyId: $paidEvents');

        // Get all unpaid events for this family (excluding converted events) with event dates
        final List<Map<String, dynamic>> unpaidEvents = await db.rawQuery('''
          SELECT ea.*, e.cost_per_family, ea.remaining, e.event_date, e.event_name as event_name_from_events
          FROM event_assignment ea
          JOIN events e ON ea.event_id = e.event_id
          WHERE ea.family_id = ? AND ea.is_paid = 0 AND (ea.is_converted IS NULL OR ea.is_converted = 0)
          ORDER BY e.event_date DESC
        ''', [familyId]);

        // Debug: Print unpaid events to see what we're getting
        print('Unpaid events for family $familyId: $unpaidEvents');

        // Get family members
        final List<Map<String, dynamic>> members = await db.query(
          'member',
          where: 'family_id = ?',
          whereArgs: [familyId],
        );

        // Calculate totals
        double totalPaid = 0;
        for (var receipt in paidEvents) {
          totalPaid += receipt['amount'] as double;
        }

        double debt = family['debt'] as double? ?? 0.0;

        // Add to families list with financial data
        familiesData.add({
          'family': family,
          'members': members,
          'paidEvents': paidEvents,
          'unpaidEvents': unpaidEvents,
          'totalPaid': totalPaid,
          'debt': debt,
        });
      }

      setState(() {
        _familiesData = familiesData;
        _isLoading = false;
      });
    } catch (e) {
      // Error loading family details: $e
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading family details: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  List<Map<String, dynamic>> get _filteredFamilies {
    if (_searchQuery.isEmpty) {
      return _familiesData;
    }

    return _familiesData.where((familyData) {
      final family = familyData['family'];
      final headName = family['head_name'] as String? ?? '';
      final address = family['address'] as String? ?? '';
      final familyId = family['family_id'] as String? ?? '';

      return headName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          address.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          familyId.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(
          _translate('searchFamilies'),
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 24,
          ),
        ),
        backgroundColor: Colors.deepPurple.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, size: 24),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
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
            icon: const Icon(Icons.refresh, size: 24),
            tooltip: 'Refresh',
            onPressed: _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.home, size: 24),
            tooltip: 'Go to Dashboard',
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                labelText: _translate('searchFamilies'),
                hintText: _translate('enterSearch'),
                prefixIcon:
                    Icon(Icons.search, color: Colors.deepPurple.shade300),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear,
                            color: Colors.deepPurple.shade300),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: Colors.deepPurple.shade100),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide(color: Colors.deepPurple.shade100),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide:
                      BorderSide(color: Colors.deepPurple.shade400, width: 2),
                ),
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),

          // Family list
          Expanded(
            child: _isLoading
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircularProgressIndicator(
                          color: Colors.deepPurple.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _translate('loadingFamilies'),
                          style: GoogleFonts.poppins(
                            color: Colors.grey.shade600,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : _filteredFamilies.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _translate('noFamiliesFound'),
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            if (_searchQuery.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  _translate('tryDifferentSearch'),
                                  style: GoogleFonts.poppins(
                                    fontSize: 14,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _filteredFamilies.length,
                        itemBuilder: (context, index) {
                          final familyData = _filteredFamilies[index];
                          final family = familyData['family'];
                          final debt = familyData['debt'] as double;
                          final members = familyData['members']
                              as List<Map<String, dynamic>>;
                          final address = family['address'] as String? ?? '';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            elevation: 4,
                            shadowColor: Colors.black.withValues(alpha: 0.08),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: InkWell(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => FamilyDetailScreen(
                                      familyData: familyData,
                                    ),
                                  ),
                                );
                              },
                              borderRadius: BorderRadius.circular(16),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    vertical: 12.0, horizontal: 8.0),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor: Colors.deepPurple.shade50,
                                    radius: 28,
                                    child: Text(
                                      family['head_name'].isNotEmpty
                                          ? family['head_name'][0].toUpperCase()
                                          : '?',
                                      style: GoogleFonts.poppins(
                                        color: Colors.deepPurple.shade700,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 24,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    family['head_name'],
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 17,
                                      color: Colors.grey.shade800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        'ID: ${family['family_id']}',
                                        style: GoogleFonts.poppins(
                                          color: Colors.deepPurple.shade700,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 14,
                                        ),
                                      ),
                                      if (address.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Icon(
                                              Icons.location_on_outlined,
                                              size: 14,
                                              color: Colors.grey.shade500,
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                address,
                                                style: GoogleFonts.poppins(
                                                  color: Colors.grey.shade600,
                                                  fontSize: 12,
                                                ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ]
                                    ],
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: debt > 0
                                              ? Colors.red.shade50
                                              : Colors.green.shade50,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          NumberFormat.currency(
                                            symbol: '₹',
                                            decimalDigits: 0,
                                          ).format(debt),
                                          style: GoogleFonts.poppins(
                                            color: debt > 0
                                                ? Colors.red.shade700
                                                : Colors.green.shade700,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${members.length} Members',
                                        style: GoogleFonts.poppins(
                                          color: Colors.grey.shade600,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

class FamilyDetailScreen extends StatelessWidget {
  final Map<String, dynamic> familyData;

  const FamilyDetailScreen({
    super.key,
    required this.familyData,
  });

  // Helper function to get translations
  String _translate(BuildContext context, String key) {
    final languageProvider =
        Provider.of<LanguageProvider>(context, listen: false);
    return _translations[languageProvider.isEnglish ? 'en' : 'ml']?[key] ?? key;
  }

  Future<void> _showPrintOptionsDialog(BuildContext context) async {
    final family = familyData['family'];
    final paidEvents = familyData['paidEvents'] as List<Map<String, dynamic>>;
    final unpaidEvents =
        familyData['unpaidEvents'] as List<Map<String, dynamic>>;

    // Convert events to transactions format for printing
    List<Map<String, dynamic>> allTransactions = [];

    // Add paid events as transactions
    for (var event in paidEvents) {
      allTransactions.add({
        'event_id': event['event_id'],
        'event_name': event['event_name'],
        'date': event['date'],
        'book_no': event['book_no'],
        'leaf_no': event['leaf_no'],
        'total_amount': event['amount'] ?? 0.0,
        'credit_amount': event['amount'] ?? 0.0,
        'balance': 0.0, // Paid events have zero balance
      });
    }

    // Add unpaid events as transactions
    for (var event in unpaidEvents) {
      allTransactions.add({
        'event_id': event['event_id'],
        'event_name': event['event_name'],
        'date': null, // Unpaid events don't have payment date
        'book_no': null,
        'leaf_no': null,
        'total_amount': event['cost_per_family'] ?? 0.0,
        'credit_amount': 0.0, // Unpaid events have zero credit
        'balance': event['remaining'] ?? event['cost_per_family'] ?? 0.0,
      });
    }

    if (allTransactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No transactions to print'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Count paid and unpaid transactions
    int paidCount = 0;
    int unpaidCount = 0;

    for (final transaction in allTransactions) {
      final balance = transaction['balance'] ?? 0.0;
      if (balance <= 0) {
        paidCount++;
      } else {
        unpaidCount++;
      }
    }

    final result = await showDialog<TransactionPrintType>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.print, color: Colors.deepPurple.shade700),
              const SizedBox(width: 8),
              const Text('Print Options'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select what you want to print:',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),

              // All Transactions Option
              Card(
                elevation: 2,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.shade100,
                    child: Icon(Icons.list_alt, color: Colors.blue.shade700),
                  ),
                  title: const Text('All Transactions'),
                  subtitle:
                      Text('${allTransactions.length} total transactions'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () =>
                      Navigator.of(context).pop(TransactionPrintType.all),
                ),
              ),
              const SizedBox(height: 8),

              // Paid Transactions Option
              Card(
                elevation: 2,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.green.shade100,
                    child:
                        Icon(Icons.check_circle, color: Colors.green.shade700),
                  ),
                  title: const Text('Paid Transactions Only'),
                  subtitle: Text('$paidCount paid transactions'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () =>
                      Navigator.of(context).pop(TransactionPrintType.paid),
                ),
              ),
              const SizedBox(height: 8),

              // Unpaid Transactions Option
              Card(
                elevation: 2,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.red.shade100,
                    child: Icon(Icons.pending, color: Colors.red.shade700),
                  ),
                  title: const Text('Unpaid Transactions Only'),
                  subtitle: Text('$unpaidCount unpaid transactions'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () =>
                      Navigator.of(context).pop(TransactionPrintType.unpaid),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      await _printMemberProfile(context, result, allTransactions);
    }
  }

  Future<void> _printMemberProfile(
      BuildContext context,
      TransactionPrintType printType,
      List<Map<String, dynamic>> allTransactions) async {
    try {
      final family = familyData['family'];

      final filePath = await generateMemberTransactionHtml(
        familyId: family['family_id'],
        headName: family['head_name'],
        address: family['address'] ?? '',
        contact: family['contact'],
        unit: family['unit'],
        allTransactions: allTransactions,
        printType: printType,
      );

      await openHtmlInBrowser(filePath);

      if (context.mounted) {
        final typeText = printType == TransactionPrintType.paid
            ? 'paid'
            : printType == TransactionPrintType.unpaid
                ? 'unpaid'
                : 'all';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Member profile ($typeText transactions) printed successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error printing member profile: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error printing: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final family = familyData['family'];
    final members = familyData['members'] as List<Map<String, dynamic>>;
    final totalPaid = familyData['totalPaid'] as double;
    final debt = familyData['debt'] as double;
    final paidEvents = familyData['paidEvents'] as List<Map<String, dynamic>>;
    final unpaidEvents =
        familyData['unpaidEvents'] as List<Map<String, dynamic>>;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(
          family['head_name'],
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        backgroundColor: Colors.deepPurple.shade700,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.print),
            tooltip: 'Print Profile',
            onPressed: () => _showPrintOptionsDialog(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Family Header Card
            Card(
              elevation: 4,
              shadowColor: Colors.black.withValues(alpha: 0.08),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: Colors.deepPurple.shade50,
                          radius: 30,
                          child: Text(
                            family['head_name'].isNotEmpty
                                ? family['head_name'][0].toUpperCase()
                                : '?',
                            style: GoogleFonts.poppins(
                              color: Colors.deepPurple.shade700,
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                family['head_name'],
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 20,
                                  color: Colors.grey.shade800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Family ID: ${family['family_id']}',
                                style: GoogleFonts.poppins(
                                  color: Colors.deepPurple.shade700,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (family['address'] != null &&
                        family['address'].toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 16.0),
                        child: Row(
                          children: [
                            Icon(Icons.location_on_outlined,
                                size: 18, color: Colors.grey.shade600),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                family['address'],
                                style: GoogleFonts.poppins(
                                  color: Colors.grey.shade600,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (family['contact'] != null &&
                        family['contact'].toString().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Row(
                          children: [
                            Icon(Icons.phone_outlined,
                                size: 18, color: Colors.grey.shade600),
                            const SizedBox(width: 8),
                            Text(
                              family['contact'],
                              style: GoogleFonts.poppins(
                                color: Colors.grey.shade600,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Financial Summary
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                _translate(context, 'financialSummary'),
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              elevation: 4,
              shadowColor: Colors.black.withValues(alpha: 0.08),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    _buildFinancialItem(
                        context,
                        _translate(context, 'totalPaid'),
                        totalPaid,
                        Colors.green.shade700),
                    const Divider(height: 24),
                    _buildFinancialItem(
                        context,
                        _translate(context, 'familyDebt'),
                        debt,
                        debt > 0 ? Colors.red.shade700 : Colors.green.shade700),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Family Members
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                '${_translate(context, 'familyMembers')} (${members.length})',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (members.isEmpty)
              Card(
                elevation: 4,
                shadowColor: Colors.black.withValues(alpha: 0.08),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Center(
                    child: Text(
                      _translate(context, 'noMembers'),
                      style: GoogleFonts.poppins(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              )
            else
              Card(
                elevation: 4,
                clipBehavior: Clip.antiAlias,
                shadowColor: Colors.black.withValues(alpha: 0.08),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowColor: WidgetStateProperty.all(
                        Colors.deepPurple.shade50.withValues(alpha: 0.5)),
                    headingTextStyle: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: Colors.deepPurple.shade700,
                      fontSize: 14,
                    ),
                    dataTextStyle: GoogleFonts.poppins(
                      color: Colors.grey.shade700,
                      fontSize: 14,
                    ),
                    columns: [
                      DataColumn(label: Text(_translate(context, 'name'))),
                      DataColumn(label: Text(_translate(context, 'relation'))),
                      DataColumn(label: Text(_translate(context, 'gender'))),
                      DataColumn(label: Text(_translate(context, 'contact'))),
                      DataColumn(label: Text(_translate(context, 'job'))),
                    ],
                    rows: members.map((member) {
                      return DataRow(
                        cells: [
                          DataCell(Text(
                            member['member_name'] ?? '-',
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w500),
                          )),
                          DataCell(Text(member['relation'] ?? '-')),
                          DataCell(Text(member['gender'] ?? '-')),
                          DataCell(Text(member['contact'] ?? '-')),
                          DataCell(Text(member['job'] ?? '-')),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              ),

            const SizedBox(height: 24),

            // Events Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                'Events', // A general title for the events section
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade800,
                ),
              ),
            ),
            const SizedBox(height: 12),

            _buildEventsExpansionTile(
              context,
              titleKey: 'paidEvents',
              events: paidEvents,
              isPaid: true,
            ),
            const SizedBox(height: 12),
            _buildEventsExpansionTile(
              context,
              titleKey: 'unpaidEvents',
              events: unpaidEvents,
              isPaid: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinancialItem(
      BuildContext context, String title, double amount, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 16,
            color: Colors.grey.shade700,
          ),
        ),
        Text(
          NumberFormat.currency(symbol: '₹', decimalDigits: 2).format(amount),
          style: GoogleFonts.poppins(
            color: color,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ],
    );
  }

  Widget _buildEventItem(BuildContext context, Map<String, dynamic> event,
      {required bool isPaid}) {
    // Debug: Print event data to see what we're getting
    print('Event data: $event');
    print('Event date value: ${event['event_date']}');
    print('Event date type: ${event['event_date'].runtimeType}');

    // Format event date if available
    String eventDateStr = '';
    if (event['event_date'] != null &&
        event['event_date'].toString().isNotEmpty &&
        event['event_date'].toString() != 'null') {
      try {
        // Handle both ISO8601 string and direct DateTime parsing
        DateTime eventDate;
        if (event['event_date'] is String) {
          eventDate = DateTime.parse(event['event_date']);
        } else {
          // If it's already a DateTime object
          eventDate = event['event_date'] as DateTime;
        }
        eventDateStr = DateFormat('dd/MM/yyyy').format(eventDate);
        print('Formatted date: $eventDateStr');
      } catch (e) {
        print('Date parsing error: $e for value: ${event['event_date']}');
        // Try alternative parsing if the first fails
        try {
          // Sometimes dates might be in a different format
          final dateStr = event['event_date'].toString();
          if (dateStr.contains('T')) {
            // ISO8601 format
            final parsedEventDate = DateTime.parse(dateStr);
            eventDateStr = DateFormat('dd/MM/yyyy').format(parsedEventDate);
            print('Alternative parsing successful: $eventDateStr');
          }
        } catch (e2) {
          print('Alternative parsing also failed: $e2');
          eventDateStr = '';
        }
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event['event_name'] ?? '-',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade800,
                    fontSize: 14,
                  ),
                ),
                // Always show date section for testing - show placeholder if no date
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_today,
                        size: 14,
                        color: eventDateStr.isNotEmpty
                            ? Colors.deepPurple.shade400
                            : Colors.grey.shade400,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        eventDateStr.isNotEmpty
                            ? eventDateStr
                            : 'No date available',
                        style: GoogleFonts.poppins(
                          color: eventDateStr.isNotEmpty
                              ? Colors.deepPurple.shade600
                              : Colors.grey.shade500,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                event['event_name'] == 'Previous Debt' && !isPaid
                    ? '-'
                    : NumberFormat.currency(
                        symbol: '₹',
                        decimalDigits: 2,
                      ).format(
                        isPaid ? event['amount'] : event['cost_per_family']),
                style: GoogleFonts.poppins(
                  color: isPaid ? Colors.green.shade700 : Colors.red.shade700,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              if (!isPaid &&
                  event['remaining'] != null &&
                  event['remaining'] != event['cost_per_family'])
                Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Text(
                    '${_translate(context, 'remaining')}: ${NumberFormat.currency(
                      symbol: '₹',
                      decimalDigits: 2,
                    ).format(event['remaining'])}',
                    style: GoogleFonts.poppins(
                      color: Colors.orange.shade800,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEventsExpansionTile(
    BuildContext context, {
    required String titleKey,
    required List<Map<String, dynamic>> events,
    required bool isPaid,
  }) {
    // For paid events, aggregate by event_id to sum up amounts for the same event
    List<Map<String, dynamic>> processedEvents = List.from(events);
    if (isPaid) {
      Map<String, Map<String, dynamic>> aggregatedEvents = {};
      for (var event in events) {
        String eventId = event['event_id']?.toString() ?? event['event_name'];
        if (!aggregatedEvents.containsKey(eventId)) {
          aggregatedEvents[eventId] = {
            'event_name': event['event_name'],
            'amount': (event['amount'] as double?) ?? 0.0,
            'event_id': event['event_id'],
            'event_date': event['event_date'], // Preserve event date
          };
        } else {
          aggregatedEvents[eventId]!['amount'] =
              (aggregatedEvents[eventId]!['amount'] as double) +
                  ((event['amount'] as double?) ?? 0.0);
          // Keep the event_date from the first occurrence if not already set
          if (aggregatedEvents[eventId]!['event_date'] == null &&
              event['event_date'] != null) {
            aggregatedEvents[eventId]!['event_date'] = event['event_date'];
          }
        }
      }
      processedEvents = aggregatedEvents.values.toList();
    }

    return Card(
      elevation: 4,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey(titleKey), // Keep expansion state on scroll
        backgroundColor: Colors.white,
        collapsedBackgroundColor: Colors.white,
        iconColor: Colors.deepPurple.shade700,
        collapsedIconColor: Colors.deepPurple.shade400,
        title: Text(
          '${_translate(context, titleKey)} (${processedEvents.length})',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: Colors.grey.shade800,
          ),
        ),
        children: processedEvents.isEmpty
            ? [
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Center(
                    child: Text(
                      _translate(
                          context, isPaid ? 'noPaidEvents' : 'noUnpaidEvents'),
                      style: GoogleFonts.poppins(
                        color: Colors.grey.shade600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ]
            : processedEvents.map((event) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0),
                  child: Column(
                    children: [
                      const Divider(height: 1),
                      _buildEventItem(context, event, isPaid: isPaid),
                    ],
                  ),
                );
              }).toList(),
      ),
    );
  }
}
