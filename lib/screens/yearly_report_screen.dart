import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import '../services/printing/yearly_report_print_service.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class YearlyData {
  final int year;
  final double previousBalance;
  final Map<String, double> eventIncome;
  final Map<String, double> expenseByDescription;
  final double totalIncome;
  final double totalExpenses;
  final double totalBalance;
  final double endingBalance;
  final double netDifference;

  YearlyData({
    required this.year,
    required this.previousBalance,
    required this.eventIncome,
    required this.expenseByDescription,
    required this.totalIncome,
    required this.totalExpenses,
    required this.totalBalance,
    required this.endingBalance,
    required this.netDifference,
  });

  Map<String, dynamic> toMap() {
    return {
      'year': year,
      'previous_balance': previousBalance,
      'event_income': eventIncome,
      'expense_by_description': expenseByDescription,
      'total_income': totalIncome,
      'total_expenses': totalExpenses,
      'total_balance': totalBalance,
      'ending_balance': endingBalance,
      'net_difference': netDifference,
    };
  }

  factory YearlyData.fromMap(Map<String, dynamic> map) {
    return YearlyData(
      year: map['year'] as int,
      previousBalance: map['previousYearBalance'] as double,
      eventIncome: Map<String, double>.from(map['eventIncome'] as Map),
      expenseByDescription:
          Map<String, double>.from(map['expenseByDescription'] as Map),
      totalIncome: map['totalIncome'] as double,
      totalExpenses: map['totalExpenses'] as double,
      totalBalance: map['totalBalance'] as double,
      endingBalance: map['endingBalance'] as double,
      netDifference: map['netDifference'] as double,
    );
  }
}

class YearlyReportScreen extends StatefulWidget {
  const YearlyReportScreen({super.key});

  @override
  State<YearlyReportScreen> createState() => _YearlyReportScreenState();
}

class _YearlyReportScreenState extends State<YearlyReportScreen> {
  final DatabaseService _databaseService = DatabaseService();
  DateTime _startDate = DateTime(DateTime.now().year, 1, 1);
  DateTime _endDate = DateTime(DateTime.now().year, 12, 31);
  bool _isLoading = true;
  Map<String, dynamic>? _yearlyData;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchYearlyData();
  }

  Future<void> _fetchYearlyData() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _yearlyData = null;
    });
    try {
      final data =
          await _databaseService.getDateRangeSummary(_startDate, _endDate);
      setState(() {
        _yearlyData = data;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (kDebugMode) {
        developer.log("Error fetching yearly data: $e",
            name: "YearlyReportScreen");
      }
    }
  }

  bool _isDateRangeEqual(
      DateTime? start1, DateTime? end1, DateTime start2, DateTime end2) {
    if (start1 == null || end1 == null) return false;
    return start1.year == start2.year &&
        start1.month == start2.month &&
        start1.day == start2.day &&
        end1.year == end2.year &&
        end1.month == end2.month &&
        end1.day == end2.day;
  }

  Future<void> _selectDateRange(BuildContext context) async {
    try {
      final DateTime now = DateTime.now();
      final DateTime lastDate = DateTime(
          now.year + 10, 12, 31); // Allow future dates for yearly reports
      DateTime? startDate = _startDate;
      DateTime? endDate = _endDate;

      await showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (BuildContext context) {
          return StatefulBuilder(
            builder: (context, setState) {
              return Container(
                height: MediaQuery.of(context).size.height * 0.85,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.shade50,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Select Date Range',
                                style: GoogleFonts.poppins(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.deepPurple.shade700,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => Navigator.pop(context),
                                color: Colors.deepPurple.shade700,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            startDate != null && endDate != null
                                ? '${DateFormat('MMM d, yyyy').format(startDate!)} - ${DateFormat('MMM d, yyyy').format(endDate!)}'
                                : 'No date range selected',
                            style: GoogleFonts.poppins(
                              color: Colors.deepPurple.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Quick Selection Options
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildQuickSelectChip(
                            'This Year',
                            () {
                              setState(() {
                                startDate = DateTime(now.year, 1, 1);
                                endDate = DateTime(now.year, 12, 31);
                              });
                            },
                            _isDateRangeEqual(
                                startDate,
                                endDate,
                                DateTime(now.year, 1, 1),
                                DateTime(now.year, 12, 31)),
                          ),
                          _buildQuickSelectChip(
                            'Last Year',
                            () {
                              setState(() {
                                startDate = DateTime(now.year - 1, 1, 1);
                                endDate = DateTime(now.year - 1, 12, 31);
                              });
                            },
                            _isDateRangeEqual(
                                startDate,
                                endDate,
                                DateTime(now.year - 1, 1, 1),
                                DateTime(now.year - 1, 12, 31)),
                          ),
                          _buildQuickSelectChip(
                            'Last 2 Years',
                            () {
                              setState(() {
                                startDate = DateTime(now.year - 2, 1, 1);
                                endDate = DateTime(now.year, 12, 31);
                              });
                            },
                            _isDateRangeEqual(
                                startDate,
                                endDate,
                                DateTime(now.year - 2, 1, 1),
                                DateTime(now.year, 12, 31)),
                          ),
                          _buildQuickSelectChip(
                            'Custom Range',
                            () async {
                              final DateTimeRange? picked =
                                  await showDateRangePicker(
                                context: context,
                                firstDate: DateTime(2000),
                                lastDate: lastDate,
                                initialDateRange:
                                    startDate != null && endDate != null
                                        ? DateTimeRange(
                                            start: startDate!, end: endDate!)
                                        : null,
                                builder: (context, child) {
                                  return Theme(
                                    data: Theme.of(context).copyWith(
                                      colorScheme: ColorScheme.light(
                                        primary: Colors.deepPurple.shade600,
                                        onPrimary: Colors.white,
                                        surface: Colors.white,
                                        onSurface: Colors.grey.shade900,
                                      ),
                                    ),
                                    child: child!,
                                  );
                                },
                              );
                              if (picked != null) {
                                setState(() {
                                  startDate = picked.start;
                                  endDate = picked.end;
                                });
                              }
                            },
                            false,
                          ),
                        ],
                      ),
                    ),

                    // Selected Range Details
                    if (startDate != null && endDate != null) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Card(
                          elevation: 0,
                          color: Colors.deepPurple.shade50,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Selected Range',
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.deepPurple.shade700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Start Date',
                                      style: GoogleFonts.poppins(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('MMM d, yyyy')
                                          .format(startDate!),
                                      style: GoogleFonts.poppins(
                                        color: Colors.deepPurple.shade700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'End Date',
                                      style: GoogleFonts.poppins(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    Text(
                                      DateFormat('MMM d, yyyy')
                                          .format(endDate!),
                                      style: GoogleFonts.poppins(
                                        color: Colors.deepPurple.shade700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Duration',
                                      style: GoogleFonts.poppins(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                    Text(
                                      '${endDate!.difference(startDate!).inDays + 1} days',
                                      style: GoogleFonts.poppins(
                                        color: Colors.deepPurple.shade700,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],

                    const Spacer(),

                    // Action Buttons
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              style: TextButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'Cancel',
                                style: GoogleFonts.poppins(
                                  color: Colors.grey.shade700,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: startDate != null && endDate != null
                                  ? () {
                                      Navigator.pop(context);
                                      setState(() {
                                        _startDate = startDate!;
                                        _endDate = endDate!;
                                      });
                                      _fetchYearlyData();

                                      // Show success feedback
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Date range updated to ${DateFormat('MMM d, yyyy').format(startDate!)} - ${DateFormat('MMM d, yyyy').format(endDate!)}',
                                            style: GoogleFonts.poppins(),
                                          ),
                                          backgroundColor: Colors.green,
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepPurple.shade600,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'Apply',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    } catch (e) {
      if (kDebugMode) {
        developer.log("Error selecting date range: $e",
            name: "YearlyReportScreen");
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error selecting date range: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildQuickSelectChip(
      String label, VoidCallback onTap, bool isSelected) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.deepPurple.shade100 : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color:
                isSelected ? Colors.deepPurple.shade300 : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            color:
                isSelected ? Colors.deepPurple.shade700 : Colors.grey.shade700,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Future<void> _printYearlyReport() async {
    if (_yearlyData == null) return;
    final filePath = await generateYearlyReportHtml(
      startDate: _startDate,
      endDate: _endDate,
      startingBalance: _yearlyData!['startingBalance'] as double? ?? 0.0,
      eventIncome: _yearlyData!['eventIncome'] as Map<String, double>,
      expenseByDescription:
          _yearlyData!['expenseByDescription'] as Map<String, double>,
      totalIncome: _yearlyData!['totalIncome'] as double? ?? 0.0,
      totalExpenses: _yearlyData!['totalExpenses'] as double? ?? 0.0,
      endingBalance: _yearlyData!['endingBalance'] as double? ?? 0.0,
    );
    await openHtmlInBrowser(filePath);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  '${DateFormat('MMM d, yyyy').format(_startDate)} - ${DateFormat('MMM d, yyyy').format(_endDate)}',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.calendar_today, size: 18),
                label: const Text('Change Date'),
                onPressed: () => _selectDateRange(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 16),
              ElevatedButton.icon(
                icon: const Icon(Icons.print, size: 18),
                label: const Text('Print'),
                onPressed: _printYearlyReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Text(_error!,
                          style: const TextStyle(color: Colors.red)))
                  : _yearlyData == null
                      ? const Center(child: Text('No data available.'))
                      : _buildYearlyReport(_yearlyData!),
        ),
      ],
    );
  }

  Widget _buildYearlyReport(Map<String, dynamic> data) {
    final Map<String, double> eventIncome =
        data['eventIncome'] as Map<String, double>;
    final Map<String, double> expenseByDescription =
        data['expenseByDescription'] as Map<String, double>;
    final double totalIncome = data['totalIncome'] as double;
    final double totalExpenses = data['totalExpenses'] as double;
    final double startingBalance = data['startingBalance'] as double? ?? 0.0;
    final double endingBalance = data['endingBalance'] as double? ?? 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            elevation: 4,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Text(
                    'Yearly Financial Report',
                    style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.indigo,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${DateFormat('dd MMM yyyy').format(_startDate)} - ${DateFormat('dd MMM yyyy').format(_endDate)}',
                    style: GoogleFonts.poppins(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      color: Colors.indigo.shade700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                  child: _buildSummaryCard(
                      'Starting Balance', startingBalance, Colors.blue)),
              const SizedBox(width: 16),
              Expanded(
                  child: _buildSummaryCard(
                      'Total Income', totalIncome, Colors.green)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                  child: _buildSummaryCard(
                      'Total Expenses', totalExpenses, Colors.red)),
              const SizedBox(width: 16),
              Expanded(
                  child: _buildSummaryCard('Ending Balance', endingBalance,
                      endingBalance >= 0 ? Colors.teal : Colors.orange)),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: _buildCombinedYearlyTable(eventIncome,
                  expenseByDescription, totalIncome, totalExpenses),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCombinedYearlyTable(
    Map<String, double> eventIncome,
    Map<String, double> expenseByDescription,
    double totalIncome,
    double totalExpenses,
  ) {
    final List<MapEntry<String, double>> incomeEntries =
        eventIncome.entries.toList();
    incomeEntries.sort((a, b) => a.key.compareTo(b.key));
    final List<MapEntry<String, double>> expenseEntries =
        expenseByDescription.entries.toList();
    final int maxRows = incomeEntries.length > expenseEntries.length
        ? incomeEntries.length
        : expenseEntries.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(Colors.grey.shade100),
              border: TableBorder.all(color: Colors.grey.shade300),
              columnSpacing: 16,
              columns: const [
                DataColumn(
                    label: Text('Income Event',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Income Amount',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Expense Description',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Expense Amount',
                        style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: [
                for (int i = 0; i < maxRows; i++)
                  DataRow(
                    cells: [
                      DataCell(i < incomeEntries.length
                          ? Text(incomeEntries[i].key)
                          : const Text('')),
                      DataCell(i < incomeEntries.length
                          ? Text(
                              '₹${incomeEntries[i].value.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold))
                          : const Text('')),
                      DataCell(i < expenseEntries.length
                          ? Text(expenseEntries[i].key)
                          : const Text('')),
                      DataCell(i < expenseEntries.length
                          ? Text(
                              '₹${expenseEntries[i].value.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  color: Colors.red,
                                  fontWeight: FontWeight.bold))
                          : const Text('')),
                    ],
                  ),
                // Summary row
                DataRow(
                  color: WidgetStateProperty.all(Colors.grey.shade200),
                  cells: [
                    const DataCell(Text('TOTAL',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('₹${totalIncome.toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Colors.green, fontWeight: FontWeight.bold))),
                    const DataCell(Text('TOTAL',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                    DataCell(Text('₹${totalExpenses.toStringAsFixed(2)}',
                        style: const TextStyle(
                            color: Colors.red, fontWeight: FontWeight.bold))),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryCard(String title, double amount, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(fontSize: 14, color: Colors.grey)),
            const SizedBox(height: 8),
            Text('₹${amount.toStringAsFixed(2)}',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
