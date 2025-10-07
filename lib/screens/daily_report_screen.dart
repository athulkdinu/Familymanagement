import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/printing/daily_report_print_service.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class DailyReportScreen extends StatefulWidget {
  const DailyReportScreen({super.key});

  @override
  State<DailyReportScreen> createState() => _DailyReportScreenState();
}

class _DailyReportScreenState extends State<DailyReportScreen> {
  final DatabaseService _databaseService = DatabaseService();
  DateTime _startDate = DateTime.now().subtract(const Duration(days: 7));
  DateTime _endDate = DateTime.now();
  bool _isLoading = true;
  Map<String, dynamic>? _dailyData;
  Map<String, dynamic>? _dailySummary;
  String? _error;
  bool _isUpdatingSummary = false;

  // Cached date formatters for better performance
  static final _dateFormatter = DateFormat('dd MMM yyyy');
  static final _shortDateFormatter = DateFormat('dd MMM');
  static final _fullDateFormatter = DateFormat('dd MMMM yyyy');
  static final _tableDateFormatter = DateFormat('dd/MM/yyyy');

  @override
  void initState() {
    super.initState();
    _fetchDailyData();
  }

  Future<void> _fetchDailyData() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _dailyData = null;
    });
    try {
      // Fetch transactions for each day in the range and combine them
      Map<String, dynamic> combinedData = {
        'common_receipts': <CommonReceipt>[],
        'member_receipts': <MemberReceipt>[],
        'expenses': <Expense>[],
      };

      // Initialize summary data
      Map<String, dynamic> combinedSummary = {
        'incoming': 0.0,
        'expense': 0.0,
        'net_balance': 0.0,
        'last_day_date': null,
      };

      // Loop through each day in the range
      for (DateTime date = _startDate;
          !date.isAfter(_endDate);
          date = date.add(const Duration(days: 1))) {
        final data = await _databaseService.getDailyTransactions(date);
        final summary = await _databaseService.getDailySummary(date);

        // Combine the data
        if (data['common_receipts'] != null) {
          (combinedData['common_receipts'] as List<CommonReceipt>)
              .addAll(data['common_receipts'] as List<CommonReceipt>);
        }

        if (data['member_receipts'] != null) {
          (combinedData['member_receipts'] as List<MemberReceipt>)
              .addAll(data['member_receipts'] as List<MemberReceipt>);
        }

        if (data['expenses'] != null) {
          (combinedData['expenses'] as List<Expense>)
              .addAll(data['expenses'] as List<Expense>);
        }

        // Combine summary - accumulate incoming and expense
        if (summary != null) {
          combinedSummary['incoming'] =
              (combinedSummary['incoming'] as double) +
                  ((summary['incoming'] as num?)?.toDouble() ?? 0.0);

          combinedSummary['expense'] = (combinedSummary['expense'] as double) +
              ((summary['expense'] as num?)?.toDouble() ?? 0.0);

          // For net_balance, just store the last day's value
          // This will effectively overwrite with each iteration,
          // leaving only the last day's net balance
          if (summary['net_balance'] != null) {
            combinedSummary['net_balance'] =
                (summary['net_balance'] as num).toDouble();
            combinedSummary['last_day_date'] = date;
          }
        }
      }

      setState(() {
        _dailyData = combinedData;
        _dailySummary = combinedSummary;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Failed to load data for date range: $e";
        _isLoading = false;
      });
      if (kDebugMode) {
        developer.log("Error fetching data for date range: $e",
            name: "DailyReportScreen");
      }
    }
  }

  Future<void> _updateDailySummary() async {
    setState(() {
      _isUpdatingSummary = true;
    });
    try {
      // Update summary for each day in the range
      for (DateTime date = _startDate;
          !date.isAfter(_endDate);
          date = date.add(const Duration(days: 1))) {
        await _databaseService.updateDailySummary(date);
      }

      // Debug: dump the daily summary table to verify it's working
      await _databaseService.dumpDailySummaryTable();

      // Refetch data
      await _fetchDailyData();

      setState(() {
        _isUpdatingSummary = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Daily summaries updated successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      setState(() {
        _isUpdatingSummary = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update daily summaries: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      if (kDebugMode) {
        developer.log("Error updating daily summaries: $e",
            name: "DailyReportScreen");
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
    // Store context references before async operations
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      final DateTime now = DateTime.now();
      final DateTime lastDate = now.add(const Duration(days: 365));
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
                                ? '${_fullDateFormatter.format(startDate!)} - ${_fullDateFormatter.format(endDate!)}'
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
                            'Today',
                            () {
                              setState(() {
                                startDate =
                                    DateTime(now.year, now.month, now.day);
                                endDate = startDate;
                              });
                            },
                            _isDateRangeEqual(
                                startDate,
                                endDate,
                                DateTime(now.year, now.month, now.day),
                                DateTime(now.year, now.month, now.day)),
                          ),
                          _buildQuickSelectChip(
                            'Last 7 Days',
                            () {
                              final DateTime end =
                                  DateTime(now.year, now.month, now.day);
                              setState(() {
                                endDate = end;
                                startDate =
                                    end.subtract(const Duration(days: 6));
                              });
                            },
                            _isDateRangeEqual(
                                startDate,
                                endDate,
                                DateTime(now.year, now.month, now.day)
                                    .subtract(const Duration(days: 6)),
                                DateTime(now.year, now.month, now.day)),
                          ),
                          _buildQuickSelectChip(
                            'Last 30 Days',
                            () {
                              final DateTime end =
                                  DateTime(now.year, now.month, now.day);
                              setState(() {
                                endDate = end;
                                startDate =
                                    end.subtract(const Duration(days: 29));
                              });
                            },
                            _isDateRangeEqual(
                                startDate,
                                endDate,
                                DateTime(now.year, now.month, now.day)
                                    .subtract(const Duration(days: 29)),
                                DateTime(now.year, now.month, now.day)),
                          ),
                          _buildQuickSelectChip(
                            'This Month',
                            () {
                              setState(() {
                                startDate = DateTime(now.year, now.month, 1);
                                endDate = DateTime(now.year, now.month + 1, 0);
                              });
                            },
                            _isDateRangeEqual(
                                startDate,
                                endDate,
                                DateTime(now.year, now.month, 1),
                                DateTime(now.year, now.month + 1, 0)),
                          ),
                          _buildQuickSelectChip(
                            'Last Month',
                            () {
                              final lastMonth =
                                  DateTime(now.year, now.month - 1);
                              setState(() {
                                startDate = DateTime(
                                    lastMonth.year, lastMonth.month, 1);
                                endDate = DateTime(now.year, now.month, 0);
                              });
                            },
                            _isDateRangeEqual(
                                startDate,
                                endDate,
                                DateTime(now.year, now.month - 1, 1),
                                DateTime(now.year, now.month, 0)),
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
                                      _fullDateFormatter.format(startDate!),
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
                                      _fullDateFormatter.format(endDate!),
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
                                      _fetchDailyData();

                                      // Show success feedback
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            'Date range updated to ${_fullDateFormatter.format(startDate!)} - ${_fullDateFormatter.format(endDate!)}',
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
            name: "DailyReportScreen");
      }
      if (mounted) {
        scaffoldMessenger.showSnackBar(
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

  Future<void> _printDailyReport() async {
    if (_dailyData == null) return;
    final List<Map<String, dynamic>> transactions = [];
    for (var receipt in _dailyData!['common_receipts'] ?? []) {
      transactions.add({
        'date': receipt.date,
        'family_id': '-',
        'payer_name': receipt.payerName ?? '-',
        'book_no': receipt.bookNo,
        'leaf_no': receipt.leafNo,
        'event': receipt.eventName ?? '-',
        'amount': receipt.amount,
        'voucher_no': '-',
        'name': '-',
        'voucher_event': '-',
        'voucher_amount': 0,
      });
    }
    for (var receipt in _dailyData!['member_receipts'] ?? []) {
      transactions.add({
        'date': receipt.date,
        'family_id': receipt.familyId,
        'payer_name': receipt.memberName,
        'book_no': receipt.bookNo,
        'leaf_no': receipt.leafNo,
        'event': receipt.eventName,
        'amount': receipt.amount,
        'voucher_no': '-',
        'name': '-',
        'voucher_event': '-',
        'voucher_amount': 0,
      });
    }
    for (var expense in _dailyData!['expenses'] ?? []) {
      transactions.add({
        'date': expense.date,
        'family_id': '-',
        'payer_name': '-',
        'book_no': '-',
        'leaf_no': '-',
        'event': '-',
        'amount': 0,
        'voucher_no': expense.voucherNo,
        'name': expense.name,
        'voucher_event': expense.description,
        'voucher_amount': expense.amount,
      });
    }
    final filePath = await generateDailyReportHtml(
      date: _startDate,
      endDate: _endDate,
      dailySummary: _dailySummary,
      transactions: transactions,
    );
    await openHtmlInBrowser(filePath);
  }

  double _calculateTotalByPaymentMode(String mode) {
    double total = 0;
    for (var receipt in _dailyData!['common_receipts'] ?? []) {
      if (receipt.paymentMode == mode) {
        total += receipt.amount;
      }
    }
    for (var receipt in _dailyData!['member_receipts'] ?? []) {
      if (receipt.paymentMode == mode) {
        total += receipt.amount;
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    double totalIncome = 0;
    double totalExpense = 0;
    List<Widget> transactionWidgets = [];

    if (_dailyData != null) {
      final List<CommonReceipt> commonReceipts =
          _dailyData!['common_receipts'] ?? [];
      final List<MemberReceipt> memberReceipts =
          _dailyData!['member_receipts'] ?? [];
      final List<Expense> expenses = _dailyData!['expenses'] ?? [];

      for (var receipt in commonReceipts) {
        totalIncome += receipt.amount;
        transactionWidgets.add(_buildTransactionTile(
          icon: Icons.receipt,
          color: Colors.green,
          title: 'Common Receipt: ${receipt.payerName}',
          subtitle: 'Book: ${receipt.bookNo}, Leaf: ${receipt.leafNo}',
          amount: receipt.amount,
          isIncome: true,
          date: receipt.date,
        ));
      }
      for (var receipt in memberReceipts) {
        totalIncome += receipt.amount;
        transactionWidgets.add(_buildTransactionTile(
          icon: Icons.person_pin_circle,
          color: Colors.teal,
          title:
              'Member Receipt: ${receipt.memberName} (Family: ${receipt.familyId})',
          subtitle: 'Event: ${receipt.eventName}',
          amount: receipt.amount,
          isIncome: true,
          date: receipt.date,
        ));
      }
      for (var expense in expenses) {
        totalExpense += expense.amount;
        transactionWidgets.add(_buildTransactionTile(
          icon: Icons.money_off,
          color: Colors.red,
          title: 'Expense: ${expense.description}',
          subtitle: 'Voucher No: ${expense.voucherNo}, Name: ${expense.name}',
          amount: expense.amount,
          isIncome: false,
          date: expense.date,
        ));
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Report: ${_dateFormatter.format(_startDate)} - ${_dateFormatter.format(_endDate)}',
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Row(
                children: [
                  ElevatedButton.icon(
                    icon: _isUpdatingSummary
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ))
                        : const Icon(Icons.update),
                    label: Text(_isUpdatingSummary
                        ? 'Updating...'
                        : 'Update Daily Summary'),
                    onPressed: _isUpdatingSummary ? null : _updateDailySummary,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: const Text('Change Date Range'),
                    onPressed: () => _selectDateRange(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.print, size: 18),
                    label: const Text('Print'),
                    onPressed: _printDailyReport,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(),
        if (_isLoading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (_error != null)
          Expanded(
              child: Center(
                  child:
                      Text(_error!, style: const TextStyle(color: Colors.red))))
        else if (transactionWidgets.isEmpty)
          const Expanded(
              child: Center(
                  child: Text('No transactions found for this date range.')))
        else
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              children: [
                _buildSummaryCard(totalIncome, totalExpense),
                if (_dailySummary != null)
                  _buildDailySummaryCard(_dailySummary!),
                const SizedBox(height: 10),
                _buildTransactionsTable(_dailyData!),
                const SizedBox(height: 20),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildSummaryCard(double income, double expense) {
    final double upiTotal = _calculateTotalByPaymentMode('UPI');
    final double cashTotal = _calculateTotalByPaymentMode('Cash');

    return Card(
      elevation: 2,
      color: Colors.grey.shade100,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem('Total Income', income, Colors.green),
                _buildSummaryItem('Total Expense', expense, Colors.red),
                _buildSummaryItem('Difference', income - expense,
                    (income - expense) >= 0 ? Colors.blue : Colors.orange),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSummaryItem('UPI Income', upiTotal, Colors.indigo),
                _buildSummaryItem('Cash Income', cashTotal, Colors.teal),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryItem(String title, double amount, Color color) {
    return Column(
      children: [
        Text(title,
            style: const TextStyle(fontSize: 14, color: Colors.black54)),
        const SizedBox(height: 4),
        Text(
          '₹${amount.toStringAsFixed(2)}',
          style: TextStyle(
              fontSize: 16, fontWeight: FontWeight.bold, color: color),
        ),
      ],
    );
  }

  Widget _buildTransactionTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required double amount,
    required bool isIncome,
    required DateTime date,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontSize: 14)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(subtitle,
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            Text(
              _dateFormatter.format(date),
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey.shade700,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
        trailing: Text(
          '${isIncome ? '+' : '-'}₹${amount.toStringAsFixed(2)}',
          style: TextStyle(
            color: isIncome ? Colors.green : Colors.red,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildDailySummaryCard(Map<String, dynamic> summary) {
    final double incoming = (summary['incoming'] as num?)?.toDouble() ?? 0.0;
    final double expense = (summary['expense'] as num?)?.toDouble() ?? 0.0;
    // Calculate difference ourselves instead of relying on the stored field
    final double difference = incoming - expense;
    final double netBalance =
        (summary['net_balance'] as num?)?.toDouble() ?? 0.0;
    final DateTime? lastDayDate = summary['last_day_date'] as DateTime?;

    String netBalanceLabel = 'Net Balance';
    if (lastDayDate != null) {
      netBalanceLabel = 'Net Balance (${_dateFormatter.format(lastDayDate)})';
    }

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(vertical: 10.0),
      color: Colors.blue.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Summary (${_shortDateFormatter.format(_startDate)} - ${_dateFormatter.format(_endDate)})',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade800,
              ),
            ),
            const Divider(),
            _buildSummaryRow('Total Income', incoming, Colors.green),
            const SizedBox(height: 4),
            _buildSummaryRow('Total Expense', expense, Colors.red),
            const SizedBox(height: 4),
            _buildSummaryRow('Difference', difference,
                difference >= 0 ? Colors.blue : Colors.orange),
            const Divider(),
            _buildSummaryRow(netBalanceLabel, netBalance,
                netBalance >= 0 ? Colors.teal : Colors.deepOrange),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, double amount, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
        Text(
          '₹${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionsTable(Map<String, dynamic> data) {
    final List<CommonReceipt> commonReceipts = data['common_receipts'] ?? [];
    final List<MemberReceipt> memberReceipts = data['member_receipts'] ?? [];
    final List<Expense> expenses = data['expenses'] ?? [];

    double totalIncome = 0;
    double totalExpense = 0;

    // Calculate totals
    for (var receipt in commonReceipts) {
      totalIncome += receipt.amount;
    }
    for (var receipt in memberReceipts) {
      totalIncome += receipt.amount;
    }
    for (var expense in expenses) {
      totalExpense += expense.amount;
    }

    return Card(
      elevation: 2,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Transactions (${_shortDateFormatter.format(_startDate)} - ${_dateFormatter.format(_endDate)})',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo.shade800,
                ),
              ),
            ),
            DataTable(
              headingRowColor: WidgetStateProperty.all(Colors.grey.shade100),
              border: TableBorder.all(color: Colors.grey.shade300),
              columnSpacing: 16,
              horizontalMargin: 16,
              columns: const [
                DataColumn(
                    label: Text('Date',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Family ID',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Payer Name',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Book No',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Leaf No',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Event',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Amount',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Payment Mode',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Voucher No',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Name',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Voucher Event',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(
                    label: Text('Voucher Amount',
                        style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: [
                // Common receipts
                ...commonReceipts.map((receipt) => DataRow(
                      cells: [
                        DataCell(
                            Text(_tableDateFormatter.format(receipt.date))),
                        const DataCell(Text('-')),
                        DataCell(Text(receipt.payerName ?? '-')),
                        DataCell(Text(receipt.bookNo)),
                        DataCell(Text(receipt.leafNo)),
                        DataCell(Text(receipt.eventName ?? '-')),
                        DataCell(Text(
                          '₹${receipt.amount.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.green, fontWeight: FontWeight.bold),
                        )),
                        DataCell(Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: receipt.paymentMode == 'UPI'
                                ? Colors.indigo.shade50
                                : Colors.teal.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            receipt.paymentMode,
                            style: TextStyle(
                              color: receipt.paymentMode == 'UPI'
                                  ? Colors.indigo.shade700
                                  : Colors.teal.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        )),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                      ],
                    )),

                // Member receipts
                ...memberReceipts.map((receipt) => DataRow(
                      cells: [
                        DataCell(
                            Text(_tableDateFormatter.format(receipt.date))),
                        DataCell(Text(receipt.familyId)),
                        DataCell(Text(receipt.memberName)),
                        DataCell(Text(receipt.bookNo)),
                        DataCell(Text(receipt.leafNo)),
                        DataCell(Text(receipt.eventName)),
                        DataCell(Text(
                          '₹${receipt.amount.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.green, fontWeight: FontWeight.bold),
                        )),
                        DataCell(Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: receipt.paymentMode == 'UPI'
                                ? Colors.indigo.shade50
                                : Colors.teal.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            receipt.paymentMode,
                            style: TextStyle(
                              color: receipt.paymentMode == 'UPI'
                                  ? Colors.indigo.shade700
                                  : Colors.teal.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        )),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                      ],
                    )),

                // Expenses
                ...expenses.map((expense) => DataRow(
                      cells: [
                        DataCell(
                            Text(_tableDateFormatter.format(expense.date))),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        const DataCell(Text('-')),
                        DataCell(Text(expense.voucherNo)),
                        DataCell(Text(expense.name)),
                        DataCell(Text(expense.description)),
                        DataCell(Text(
                          '₹${expense.amount.toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.red, fontWeight: FontWeight.bold),
                        )),
                      ],
                    )),

                // Summary row
                DataRow(
                  color: WidgetStateProperty.all(Colors.indigo.shade50),
                  cells: [
                    const DataCell(Text('SUMMARY',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    DataCell(Text(
                      'Income: ₹${totalIncome.toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Colors.green, fontWeight: FontWeight.bold),
                    )),
                    DataCell(Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'UPI: ₹${_calculateTotalByPaymentMode('UPI').toStringAsFixed(2)}',
                          style: TextStyle(
                            color: Colors.indigo.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          'Cash: ₹${_calculateTotalByPaymentMode('Cash').toStringAsFixed(2)}',
                          style: TextStyle(
                            color: Colors.teal.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    )),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    DataCell(Text(
                      'Expense: ₹${totalExpense.toStringAsFixed(2)}',
                      style: const TextStyle(
                          color: Colors.red, fontWeight: FontWeight.bold),
                    )),
                  ],
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Note: Displays all transactions for the selected date range.',
                style: TextStyle(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
