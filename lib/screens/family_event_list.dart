import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../models/models.dart';
import 'package:provider/provider.dart';
import '../providers/language_provider.dart';
import '../services/printing/family_list_print_service.dart';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:shimmer/shimmer.dart';

// Add Material 3 support
import 'package:flutter/material.dart'
    show ThemeData, ColorScheme, MaterialStateProperty;

class FamilyEventList extends StatefulWidget {
  final String familyId;
  final String headName;

  const FamilyEventList({
    Key? key,
    required this.familyId,
    required this.headName,
  }) : super(key: key);

  @override
  State<FamilyEventList> createState() => _FamilyEventListState();
}

class _FamilyEventListState extends State<FamilyEventList>
    with SingleTickerProviderStateMixin {
  final DatabaseService _databaseService = DatabaseService();
  bool _isLoading = true;
  bool _isError = false;
  String _errorMessage = '';
  List<Map<String, dynamic>> _paidEvents = [];
  List<Map<String, dynamic>> _unpaidEvents = [];
  List<Map<String, dynamic>> _partialEvents = [];
  double _totalDue = 0;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedTab = 0; // 0: All, 1: Paid, 2: Partial, 3: Unpaid
  final List<String> _tabKeys = ['all', 'paid', 'partial', 'unpaid'];

  // Sorting and filtering
  String _currentSortBy = 'date'; // date, amount, name, status
  bool _sortAscending = false;
  List<String> _quickFilters = [];
  bool _showQuickFilters = false;

  // Translation map
  static const Map<String, Map<String, String>> _translations = {
    'en': {
      'financialSummary': 'Financial Summary',
      'totalAmountDue': 'Total amount due',
      'totalDue': 'Total Due',
      'paidEvents': 'Paid Events',
      'partiallyPaidEvents': 'Partially Paid Events',
      'unpaidEvents': 'Unpaid Events',
      'paid': 'Paid',
      'partial': 'Partial',
      'unpaid': 'Unpaid',
      'converted': 'Converted',
      'total': 'Total',
      'paidLabel': 'Paid',
      'remaining': 'Remaining',
      'eventDetails': 'Event Details',
      'familyHead': 'Family Head',
      'familyId': 'Family ID',
      'unit': 'Unit',
      'searchEvents': 'Search events...',
      'print': 'Print',
      'refresh': 'Refresh',
      'noReceiptsFound': 'No receipts found',
      'totalAmount': 'Total Amount',
      'date': 'Date',
      'close': 'Close',
      'sortBy': 'Sort by',
      'sortByDate': 'Date',
      'sortByAmount': 'Amount',
      'sortByName': 'Name',
      'sortByStatus': 'Status',
      'ascending': 'Ascending',
      'descending': 'Descending',
      'quickFilters': 'Quick Filters',
      'highAmount': 'High Amount',
      'lowAmount': 'Low Amount',
      'recent': 'Recent',
      'older': 'Older',
      'thisMonth': 'This Month',
      'quickActions': 'Quick Actions',
    },
    'ml': {
      'financialSummary': 'സാമ്പത്തിക സംഗ്രഹം',
      'totalAmountDue': 'മൊത്തം കുടിശ്ശിക',
      'totalDue': 'മൊത്തം കുടിശ്ശിക',
      'paidEvents': 'പണം നൽകിയ ഇവന്റുകൾ',
      'partiallyPaidEvents': 'ഭാഗികമായി നൽകിയ ഇവന്റുകൾ',
      'unpaidEvents': 'പണം നൽകാത്ത ഇവന്റുകൾ',
      'paid': 'പണം നൽകി',
      'partial': 'ഭാഗികം',
      'unpaid': 'നൽകാത്തത്',
      'converted': 'കടമായി  മാറ്റിയിരിക്കുന്നു',
      'total': 'മൊത്തം',
      'paidLabel': 'പണം നൽകി',
      'remaining': 'ബാക്കി',
      'eventDetails': 'ഇവന്റ് വിശദാംശങ്ങൾ',
      'familyHead': 'കുടുംബ തലവൻ',
      'familyId': 'കുടുംബ ഐഡി',
      'unit': 'യൂണിറ്റ്',
      'searchEvents': 'ഇവന്റുകൾ തിരയുക...',
      'print': 'പ്രിന്റ്',
      'refresh': 'പുതുക്കുക',
      'noReceiptsFound': 'രസീതുകൾ കണ്ടെത്തിയില്ല',
      'totalAmount': 'മൊത്തം തുക',
      'date': 'തീയതി',
      'close': 'അടയ്ക്കുക',
      'sortBy': 'അടുക്കുക',
      'sortByDate': 'തീയതി',
      'sortByAmount': 'തുക',
      'sortByName': 'പേര്',
      'sortByStatus': 'സ്റ്റാറ്റസ്',
      'ascending': 'കുറഞ്ഞത് മുതൽ',
      'descending': 'കൂടിയത് മുതൽ',
      'quickFilters': 'വേഗത്തിലുള്ള ഫിൽട്ടറുകൾ',
      'highAmount': 'ഉയർന്ന തുക',
      'lowAmount': 'കുറഞ്ഞ തുക',
      'recent': 'സമീപകാലത്തെ',
      'older': 'പഴയത്',
      'thisMonth': 'ഈ മാസം',
      'quickActions': 'വേഗത്തിലുള്ള പ്രവർത്തനങ്ങൾ',
    },
  };

  String _translate(String key) {
    final isEnglish =
        Provider.of<LanguageProvider>(context, listen: false).isEnglish;
    return _translations[isEnglish ? 'en' : 'ml']?[key] ?? key;
  }

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeIn,
      ),
    );
    _loadFamilyEvents();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFamilyEvents() async {
    setState(() {
      _isLoading = true;
      _isError = false;
    });

    try {
      final family = await _databaseService.getFamily(widget.familyId);
      if (family != null) {
        _totalDue = family.debt;
      }

      final eventAssignments =
          await _databaseService.getEventAssignmentsByFamilyId(widget.familyId);
      final events = await _databaseService.getAllEvents();
      final receipts =
          await _databaseService.getReceiptsByFamilyId(widget.familyId);

      List<Map<String, dynamic>> paidEvents = [];
      List<Map<String, dynamic>> unpaidEvents = [];
      List<Map<String, dynamic>> partialEvents = [];

      for (var assignment in eventAssignments) {
        final event = events.firstWhere((e) => e.eventId == assignment.eventId);
        final eventReceipts =
            receipts.where((r) => r['event_id'] == assignment.eventId).toList();

        final totalPaid = eventReceipts.fold<double>(
            0, (sum, receipt) => sum + (receipt['amount'] as double));

        final totalAmount = event.eventName == "Previous Debt"
            ? (family?.initialDebt ?? 0.0)
            : event.costPerFamily;

        final eventData = {
          'eventId': event.eventId,
          'eventName': event.eventName,
          'eventDate': event.eventDate,
          'totalAmount': totalAmount,
          'paid': totalPaid,
          'remaining': assignment.remaining,
          'isConverted': event.converted == 1,
          'receipts': eventReceipts,
        };

        if (totalPaid == 0) {
          unpaidEvents.add(eventData);
        } else if (totalPaid == totalAmount) {
          paidEvents.add(eventData);
        } else {
          partialEvents.add(eventData);
        }
      }

      setState(() {
        _paidEvents = paidEvents;
        _unpaidEvents = unpaidEvents;
        _partialEvents = partialEvents;
        _isLoading = false;
      });
      _animationController.forward();
    } catch (e) {
      setState(() {
        _isError = true;
        _errorMessage = 'Error loading events: $e';
        _isLoading = false;
      });
    }
  }

  Widget _buildLoadingSkeleton() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          ...List.generate(
              3,
              (index) => Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: Container(
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  )),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 48,
            color: Colors.red.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'Oops! Something went wrong',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.red.shade700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _errorMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _loadFamilyEvents,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Try Again'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo.shade700,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.event_busy,
            size: 60,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 12),
          Text(
            'No Events Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'There are no events associated with this family yet.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndSort() {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value.toLowerCase();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: _translate('searchEvents'),
                    hintStyle:
                        TextStyle(fontSize: 14, color: Colors.grey.shade500),
                    prefixIcon: Icon(Icons.search,
                        color: Colors.grey.shade500, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _searchQuery = '';
                              });
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                  ),
                ),
              ),
              Container(
                height: 40,
                width: 1,
                color: Colors.grey.shade300,
                margin: const EdgeInsets.symmetric(horizontal: 8),
              ),
              IconButton(
                icon: Icon(
                  Icons.sort,
                  color: Colors.indigo.shade700,
                  size: 20,
                ),
                onPressed: _showSortOptions,
                tooltip: _translate('sortBy'),
              ),
              IconButton(
                icon: Icon(
                  _showQuickFilters ? Icons.filter_list : Icons.filter_list_off,
                  color: _quickFilters.isNotEmpty
                      ? Colors.indigo.shade700
                      : Colors.grey.shade500,
                  size: 20,
                ),
                onPressed: () {
                  setState(() {
                    _showQuickFilters = !_showQuickFilters;
                  });
                },
                tooltip: _translate('quickFilters'),
              ),
            ],
          ),
        ),
        if (_showQuickFilters) _buildQuickFilters(),
      ],
    );
  }

  Widget _buildQuickFilters() {
    final filterOptions = [
      {
        'key': 'highAmount',
        'label': _translate('highAmount'),
        'icon': Icons.trending_up
      },
      {
        'key': 'lowAmount',
        'label': _translate('lowAmount'),
        'icon': Icons.trending_down
      },
      {'key': 'recent', 'label': _translate('recent'), 'icon': Icons.schedule},
      {'key': 'older', 'label': _translate('older'), 'icon': Icons.access_time},
      {
        'key': 'thisMonth',
        'label': _translate('thisMonth'),
        'icon': Icons.calendar_month
      },
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _translate('quickFilters'),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: filterOptions.map((option) {
              final isSelected = _quickFilters.contains(option['key']);
              return FilterChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      option['icon'] as IconData,
                      size: 14,
                      color: isSelected ? Colors.white : Colors.indigo.shade700,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      option['label'] as String,
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            isSelected ? Colors.white : Colors.indigo.shade700,
                      ),
                    ),
                  ],
                ),
                selected: isSelected,
                onSelected: (selected) {
                  setState(() {
                    if (selected) {
                      _quickFilters.add(option['key'] as String);
                    } else {
                      _quickFilters.remove(option['key']);
                    }
                  });
                },
                selectedColor: Colors.indigo.shade700,
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: isSelected
                      ? Colors.indigo.shade700
                      : Colors.grey.shade300,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              );
            }).toList(),
          ),
          if (_quickFilters.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: TextButton.icon(
                onPressed: () {
                  setState(() {
                    _quickFilters.clear();
                  });
                },
                icon: const Icon(Icons.clear, size: 14),
                label: const Text('Clear All', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.red.shade600,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _filterEvents(List<Map<String, dynamic>> events) {
    var filteredEvents = events;

    // Search filter
    if (_searchQuery.isNotEmpty) {
      filteredEvents = filteredEvents.where((event) {
        final eventName = event['eventName'].toString().toLowerCase();
        final eventDate =
            DateFormat('dd/MM/yyyy').format(event['eventDate']).toLowerCase();
        return eventName.contains(_searchQuery) ||
            eventDate.contains(_searchQuery);
      }).toList();
    }

    // Quick filters
    for (String filter in _quickFilters) {
      switch (filter) {
        case 'highAmount':
          filteredEvents = filteredEvents
              .where((event) => event['totalAmount'] > 1000)
              .toList();
          break;
        case 'lowAmount':
          filteredEvents = filteredEvents
              .where((event) => event['totalAmount'] <= 1000)
              .toList();
          break;
        case 'recent':
          final oneMonthAgo = DateTime.now().subtract(const Duration(days: 30));
          filteredEvents = filteredEvents
              .where((event) =>
                  (event['eventDate'] as DateTime).isAfter(oneMonthAgo))
              .toList();
          break;
        case 'older':
          final oneMonthAgo = DateTime.now().subtract(const Duration(days: 30));
          filteredEvents = filteredEvents
              .where((event) =>
                  (event['eventDate'] as DateTime).isBefore(oneMonthAgo))
              .toList();
          break;
        case 'thisMonth':
          final now = DateTime.now();
          final startOfMonth = DateTime(now.year, now.month, 1);
          final endOfMonth = DateTime(now.year, now.month + 1, 0);
          filteredEvents = filteredEvents.where((event) {
            final eventDate = event['eventDate'] as DateTime;
            return eventDate.isAfter(startOfMonth) &&
                eventDate.isBefore(endOfMonth.add(const Duration(days: 1)));
          }).toList();
          break;
      }
    }

    return _sortEvents(filteredEvents);
  }

  List<Map<String, dynamic>> _sortEvents(List<Map<String, dynamic>> events) {
    switch (_currentSortBy) {
      case 'date':
        events.sort((a, b) => _sortAscending
            ? (a['eventDate'] as DateTime).compareTo(b['eventDate'] as DateTime)
            : (b['eventDate'] as DateTime)
                .compareTo(a['eventDate'] as DateTime));
        break;
      case 'amount':
        events.sort((a, b) => _sortAscending
            ? a['totalAmount'].compareTo(b['totalAmount'])
            : b['totalAmount'].compareTo(a['totalAmount']));
        break;
      case 'name':
        events.sort((a, b) => _sortAscending
            ? a['eventName'].toString().compareTo(b['eventName'].toString())
            : b['eventName'].toString().compareTo(a['eventName'].toString()));
        break;
      case 'status':
        events.sort((a, b) {
          final statusA = _getEventStatus(a);
          final statusB = _getEventStatus(b);
          return _sortAscending
              ? statusA.compareTo(statusB)
              : statusB.compareTo(statusA);
        });
        break;
    }
    return events;
  }

  String _getEventStatus(Map<String, dynamic> event) {
    final totalPaid = event['paid'] as double;
    final totalAmount = event['totalAmount'] as double;

    if (totalPaid == 0) return 'Unpaid';
    if (totalPaid == totalAmount) return 'Paid';
    return 'Partial';
  }

  void _showSortOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.sort, color: Colors.indigo.shade700),
                  const SizedBox(width: 8),
                  Text(
                    _translate('sortBy'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo.shade900,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            _buildSortOption(
                'date', _translate('sortByDate'), Icons.calendar_today),
            _buildSortOption(
                'amount', _translate('sortByAmount'), Icons.currency_rupee),
            _buildSortOption(
                'name', _translate('sortByName'), Icons.text_fields),
            _buildSortOption('status', _translate('sortByStatus'), Icons.info),
            const Divider(height: 1),
            ListTile(
              leading: Icon(
                _sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                color: Colors.indigo.shade700,
              ),
              title: Text(
                _sortAscending
                    ? _translate('ascending')
                    : _translate('descending'),
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              trailing: Switch(
                value: _sortAscending,
                onChanged: (value) {
                  setState(() {
                    _sortAscending = value;
                  });
                  Navigator.pop(context);
                },
                activeColor: Colors.indigo.shade700,
              ),
              onTap: () {
                setState(() {
                  _sortAscending = !_sortAscending;
                });
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSortOption(String sortKey, String title, IconData icon) {
    final isSelected = _currentSortBy == sortKey;
    return ListTile(
      leading: Icon(
        icon,
        color: isSelected ? Colors.indigo.shade700 : Colors.grey.shade600,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? Colors.indigo.shade900 : Colors.black87,
        ),
      ),
      trailing:
          isSelected ? Icon(Icons.check, color: Colors.indigo.shade700) : null,
      onTap: () {
        setState(() {
          _currentSortBy = sortKey;
        });
        Navigator.pop(context);
      },
    );
  }

  Widget _buildCompactFinancialSummary() {
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.indigo.shade600, Colors.indigo.shade800],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.indigo.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.account_balance_wallet,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _translate('totalDue'),
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.9),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    currencyFormat.format(_totalDue),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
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

  Widget _buildCompactFamilyInfo() {
    return FutureBuilder<Family?>(
      future: _databaseService.getFamily(widget.familyId),
      builder: (context, snapshot) {
        final family = snapshot.data;
        return Container(
          margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: Colors.indigo.shade100,
                child: Icon(
                  Icons.person,
                  color: Colors.indigo.shade700,
                  size: 18,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.headName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(
                          'ID: ${widget.familyId}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        if (family?.unit != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            '• Unit: ${family!.unit}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    IconData icon;
    Color color;
    switch (status) {
      case 'Paid':
        icon = Icons.check_circle;
        color = Colors.green.shade600;
        break;
      case 'Unpaid':
        icon = Icons.cancel;
        color = Colors.orange.shade700;
        break;
      case 'Partial':
        icon = Icons.hourglass_bottom;
        color = Colors.blue.shade700;
        break;
      default:
        icon = Icons.info;
        color = Colors.grey.shade600;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 12),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactEventCard(Map<String, dynamic> event, String status) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: () => _showReceiptDetails(context, event),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.indigo.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.event,
                      color: Colors.indigo.shade700,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event['eventName'],
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateFormat.format(event['eventDate']),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildStatusBadge(status),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => _showReceiptDetails(context, event),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.indigo.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.indigo.shade200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.receipt,
                                size: 12,
                                color: Colors.indigo.shade700,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Details',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.indigo.shade700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (event['isConverted'] == true) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.purple.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.sync,
                        size: 12,
                        color: Colors.purple.shade700,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _translate('converted'),
                        style: TextStyle(
                          color: Colors.purple.shade700,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildCompactAmountInfo(
                            'Total', event['totalAmount'], currencyFormat),
                        _buildCompactAmountInfo(
                            'Paid', event['paid'], currencyFormat),
                        _buildCompactAmountInfo(
                            'Due', event['remaining'], currencyFormat),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactAmountInfo(
      String label, double amount, NumberFormat formatter) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade600,
            fontSize: 10,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          formatter.format(amount),
          style: TextStyle(
            color: label == 'Due' && amount > 0
                ? Colors.red.shade600
                : label == 'Paid' && amount > 0
                    ? Colors.green.shade600
                    : Colors.grey.shade700,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  void _showPaymentDialog(BuildContext context, Map<String, dynamic> event) {
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0);
    final amountController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.payment, color: Colors.green.shade700),
            const SizedBox(width: 8),
            const Text('Quick Payment'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              event['eventName'],
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Due Amount:'),
                Text(
                  currencyFormat.format(event['remaining']),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Payment Amount',
                prefixText: '₹ ',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    amountController.text = event['remaining'].toString();
                  },
                  child: const Text('Full Amount'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    final half = (event['remaining'] / 2);
                    amountController.text = half.toStringAsFixed(0);
                  },
                  child: const Text('Half Amount'),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              // TODO: Implement payment functionality
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Payment feature coming soon!'),
                  backgroundColor: Colors.orange,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
            ),
            child: const Text('Pay Now'),
          ),
        ],
      ),
    );
  }

  void _showReceiptDetails(BuildContext context, Map<String, dynamic> event) {
    final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0);
    final dateFormat = DateFormat('dd/MM/yyyy');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.85,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.indigo.shade700,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.receipt_long,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event['eventName'],
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              dateFormat.format(event['eventDate']),
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white.withOpacity(0.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                border: Border(
                  bottom: BorderSide(
                    color: Colors.indigo.shade100,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _translate('totalAmount'),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        currencyFormat.format(event['totalAmount']),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.indigo.shade900,
                        ),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _translate('remaining'),
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        currencyFormat.format(event['remaining']),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _databaseService
                    .getReceiptsByFamilyId(widget.familyId)
                    .then((receipts) => receipts
                        .where((r) => r['event_id'] == event['eventId'])
                        .toList()),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.receipt_long,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            _translate('noReceiptsFound'),
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: snapshot.data!.length,
                    separatorBuilder: (context, index) => Divider(
                      color: Colors.grey.shade200,
                      height: 1,
                    ),
                    itemBuilder: (context, index) {
                      final receipt = snapshot.data![index];
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Colors.grey.shade200,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.indigo.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.book,
                                        size: 16,
                                        color: Colors.indigo.shade700,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Book No: ${receipt['book_no'] ?? 'N/A'}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(8),
                                      decoration: BoxDecoration(
                                        color: Colors.green.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.article,
                                        size: 16,
                                        color: Colors.green.shade700,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Leaf No: ${receipt['leaf_no'] ?? 'N/A'}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        color: Colors.grey.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today,
                                      size: 16,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      dateFormat.format(
                                          DateTime.parse(receipt['date'])),
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.currency_rupee,
                                      size: 16,
                                      color: Colors.green.shade700,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      currencyFormat.format(receipt['amount']),
                                      style: TextStyle(
                                        color: Colors.green.shade700,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactSegmentedControl() {
    final isEnglish =
        Provider.of<LanguageProvider>(context, listen: false).isEnglish;
    final labels = [
      isEnglish ? 'All' : 'എല്ലാം',
      _translate('paid'),
      _translate('partial'),
      _translate('unpaid'),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Container(
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 6,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Row(
          children: List.generate(labels.length, (index) {
            final selected = _selectedTab == index;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedTab = index;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeInOut,
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color:
                        selected ? Colors.indigo.shade700 : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Text(
                      labels[index],
                      style: TextStyle(
                        color: selected ? Colors.white : Colors.indigo.shade700,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getFilteredEvents() {
    switch (_selectedTab) {
      case 1:
        return _filterEvents(_paidEvents);
      case 2:
        return _filterEvents(_partialEvents);
      case 3:
        return _filterEvents(_unpaidEvents);
      default:
        return [
          ..._filterEvents(_paidEvents).map((e) => {...e, 'status': 'Paid'}),
          ..._filterEvents(_partialEvents)
              .map((e) => {...e, 'status': 'Partial'}),
          ..._filterEvents(_unpaidEvents)
              .map((e) => {...e, 'status': 'Unpaid'}),
        ];
    }
  }

  String _getCurrentHeading() {
    switch (_selectedTab) {
      case 1:
        return _translate('paidEvents');
      case 2:
        return _translate('partiallyPaidEvents');
      case 3:
        return _translate('unpaidEvents');
      default:
        return _translate('eventDetails');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      floatingActionButton: _buildQuickActionsFAB(),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 100,
            floating: true,
            pinned: true,
            stretch: true,
            backgroundColor: Colors.indigo.shade700,
            systemOverlayStyle: SystemUiOverlayStyle.light,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Event Details',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.indigo.shade700,
                      Colors.indigo.shade900,
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.print, size: 22),
                onPressed: () => _showPrintDialog(context),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 22),
                onPressed: _loadFamilyEvents,
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: _buildCompactFamilyInfo(),
          ),
          SliverToBoxAdapter(
            child: _buildCompactFinancialSummary(),
          ),
          SliverToBoxAdapter(
            child: _buildSearchAndSort(),
          ),
          SliverToBoxAdapter(
            child: _buildCompactSegmentedControl(),
          ),
          if (_isLoading)
            SliverToBoxAdapter(
              child: _buildLoadingSkeleton(),
            )
          else if (_isError)
            SliverFillRemaining(
              child: _buildErrorState(),
            )
          else if (_paidEvents.isEmpty &&
              _unpaidEvents.isEmpty &&
              _partialEvents.isEmpty)
            SliverFillRemaining(
              child: _buildEmptyState(),
            )
          else
            SliverList(
              delegate: SliverChildListDelegate([
                if (_getFilteredEvents().isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Text(
                      _getCurrentHeading(),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo.shade900,
                      ),
                    ),
                  ),
                  ..._getFilteredEvents().map((event) =>
                      _buildCompactEventCard(event, event['status'] ?? '')),
                ],
                const SizedBox(height: 16),
              ]),
            ),
        ],
      ),
    );
  }

  Widget _buildQuickActionsFAB() {
    return FloatingActionButton(
      onPressed: _showQuickActions,
      backgroundColor: Colors.indigo.shade700,
      child: const Icon(Icons.flash_on, color: Colors.white),
      tooltip: _translate('quickActions'),
    );
  }

  void _showQuickActions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.flash_on, color: Colors.indigo.shade700),
                  const SizedBox(width: 8),
                  Text(
                    _translate('quickActions'),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo.shade900,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            _buildQuickActionTile(
              icon: Icons.refresh,
              title: 'Refresh Data',
              subtitle: 'Reload all event information',
              onTap: () {
                Navigator.pop(context);
                _loadFamilyEvents();
              },
            ),
            _buildQuickActionTile(
              icon: Icons.print,
              title: 'Print Report',
              subtitle: 'Generate printable report',
              onTap: () {
                Navigator.pop(context);
                _showPrintDialog(context);
              },
            ),
            _buildQuickActionTile(
              icon: Icons.clear_all,
              title: 'Clear Filters',
              subtitle: 'Reset all filters and search',
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                  _quickFilters.clear();
                  _selectedTab = 0;
                  _currentSortBy = 'date';
                  _sortAscending = false;
                  _showQuickFilters = false;
                });
              },
            ),
            _buildQuickActionTile(
              icon: Icons.filter_alt,
              title: 'Show Unpaid Only',
              subtitle: 'Filter to show only unpaid events',
              onTap: () {
                Navigator.pop(context);
                setState(() {
                  _selectedTab = 3; // Unpaid tab
                });
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.indigo.shade50,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Colors.indigo.shade700),
      ),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
      ),
      onTap: onTap,
    );
  }

  void _showPrintDialog(BuildContext context) {
    bool includePaid = true;
    bool includeUnpaid = true;
    bool includePartial = true;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Print Options'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CheckboxListTile(
                    title: const Text('Include Paid Events'),
                    value: includePaid,
                    onChanged: (bool? value) {
                      setState(() {
                        includePaid = value ?? true;
                      });
                    },
                  ),
                  CheckboxListTile(
                    title: const Text('Include Partially Paid Events'),
                    value: includePartial,
                    onChanged: (bool? value) {
                      setState(() {
                        includePartial = value ?? true;
                      });
                    },
                  ),
                  CheckboxListTile(
                    title: const Text('Include Unpaid Events'),
                    value: includeUnpaid,
                    onChanged: (bool? value) {
                      setState(() {
                        includeUnpaid = value ?? true;
                      });
                    },
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    try {
                      final filePath = await generateEventListHtml(
                        paidEvents: _paidEvents,
                        unpaidEvents: _unpaidEvents,
                        partialEvents: _partialEvents,
                        familyHeadName: widget.headName,
                        includePaid: includePaid,
                        includeUnpaid: includeUnpaid,
                        includePartial: includePartial,
                        familyDebt: _totalDue,
                      );
                      await openHtmlInBrowser(filePath);
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Error generating print: $e')),
                        );
                      }
                    }
                  },
                  child: const Text('Print'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
