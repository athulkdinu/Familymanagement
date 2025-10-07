import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../services/database_service.dart';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../services/printing/monthly_report_print_service.dart';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';

class MonthlyData {
  final int month;
  final int year;
  final double previousBalance;
  final Map<String, double> eventIncome;
  final Map<String, double> expenseByDescription;
  final double totalIncome;
  final double totalExpenses;
  final double totalBalance;
  final double endingBalance;
  final double netDifference;

  MonthlyData({
    required this.month,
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
      'month': month,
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

  factory MonthlyData.fromMap(Map<String, dynamic> map) {
    return MonthlyData(
      month: map['month'] as int,
      year: map['year'] as int,
      previousBalance: map['previousMonthBalance'] as double,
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

class MonthlyReportScreen extends StatefulWidget {
  const MonthlyReportScreen({super.key});

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  final DatabaseService _databaseService = DatabaseService();
  bool _isLoading = false;
  DateTime _startMonth = DateTime.now();
  DateTime _endMonth = DateTime.now();
  MonthlyData? _monthlyData;

  @override
  void initState() {
    super.initState();
    _fetchMonthlyData();
  }

  Future<void> _fetchMonthlyData() async {
    setState(() {
      _isLoading = true;
      _monthlyData = null;
    });
    try {
      final database = await _databaseService.database;
      double previousBalance = 0.0;

      // Calculate the date 1 year ago from the start month
      final DateTime oneYearAgo = DateTime(
        _startMonth.month == 1 ? _startMonth.year - 1 : _startMonth.year,
        _startMonth.month == 1 ? 12 : _startMonth.month - 1,
      );

      // First try to get the month before start month's ending balance
      final List<Map<String, dynamic>> previousMonthData = await database.query(
        'monthly_summary',
        where: 'month = ? AND year = ?',
        whereArgs: [
          _startMonth.month == 1 ? 12 : _startMonth.month - 1,
          _startMonth.month == 1 ? _startMonth.year - 1 : _startMonth.year
        ],
      );

      if (previousMonthData.isNotEmpty) {
        previousBalance =
            previousMonthData.first['ending_balance'] as double? ?? 0.0;
      } else {
        // If previous month not found, search for the last available month within the past year
        final List<Map<String, dynamic>> lastAvailableMonth =
            await database.rawQuery('''
          SELECT ending_balance, month, year
          FROM monthly_summary
          WHERE (year > ? OR (year = ? AND month >= ?))
            AND (year < ? OR (year = ? AND month < ?))
          ORDER BY year DESC, month DESC
          LIMIT 1
        ''', [
          oneYearAgo.year,
          oneYearAgo.year,
          oneYearAgo.month,
          _startMonth.year,
          _startMonth.year,
          _startMonth.month,
        ]);

        if (lastAvailableMonth.isNotEmpty) {
          previousBalance =
              lastAvailableMonth.first['ending_balance'] as double? ?? 0.0;
          print(
              'Using ending balance from ${lastAvailableMonth.first['month']}/${lastAvailableMonth.first['year']}');
        } else {
          if (kDebugMode)
            developer.log(
                'No previous balance found within the last year, using 0.0',
                name: 'MonthlyReportScreen');
        }
      }

      // Fetch data for the date range
      Map<String, double> combinedEventIncome = {};
      Map<String, double> combinedExpenseByDescription = {};
      double totalIncome = 0.0;
      double totalExpenses = 0.0;

      // Iterate through each month in the range
      DateTime currentMonth = DateTime(_startMonth.year, _startMonth.month, 1);
      final DateTime endDate = DateTime(_endMonth.year, _endMonth.month, 1);

      while (currentMonth.isBefore(endDate) ||
          currentMonth.isAtSameMomentAs(endDate)) {
        final data = await _databaseService.getDetailedMonthlySummary(
            currentMonth.year, currentMonth.month);

        // Combine event income
        final eventIncome =
            Map<String, double>.from(data['eventIncome'] as Map);
        for (final entry in eventIncome.entries) {
          combinedEventIncome[entry.key] =
              (combinedEventIncome[entry.key] ?? 0) + entry.value;
        }

        // Combine expenses
        final expenseByDescription =
            Map<String, double>.from(data['expenseByDescription'] as Map);
        for (final entry in expenseByDescription.entries) {
          combinedExpenseByDescription[entry.key] =
              (combinedExpenseByDescription[entry.key] ?? 0) + entry.value;
        }

        totalIncome += data['totalIncome'] as double;
        totalExpenses += data['totalExpenses'] as double;

        // Move to next month
        if (currentMonth.month == 12) {
          currentMonth = DateTime(currentMonth.year + 1, 1, 1);
        } else {
          currentMonth = DateTime(currentMonth.year, currentMonth.month + 1, 1);
        }
      }

      // Calculate the proper values
      final double totalBalance = totalIncome + previousBalance;
      final double endingBalance = totalBalance - totalExpenses;
      final double netDifference = totalIncome - totalExpenses;

      setState(() {
        _monthlyData = MonthlyData(
          month: _startMonth.month,
          year: _startMonth.year,
          previousBalance: previousBalance,
          eventIncome: combinedEventIncome,
          expenseByDescription: combinedExpenseByDescription,
          totalIncome: totalIncome,
          totalExpenses: totalExpenses,
          totalBalance: totalBalance,
          endingBalance: endingBalance,
          netDifference: netDifference,
        );
        _isLoading = false;
      });
    } catch (e) {
      if (kDebugMode)
        developer.log("Error fetching monthly data: $e",
            name: "MonthlyReportScreen");
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _updateMonthlySummary() async {
    setState(() => _isLoading = true);
    try {
      final db = await _databaseService.database;
      final DateTime now = DateTime.now();
      final DateTime currentMonth = DateTime(now.year, now.month, 1);

      // Start from the selected start month and go up to current month
      DateTime processingMonth =
          DateTime(_startMonth.year, _startMonth.month, 1);

      // Get the initial previous balance (month before the start month)
      final DateTime beforeStartMonth = DateTime(
          _startMonth.month == 1 ? _startMonth.year - 1 : _startMonth.year,
          _startMonth.month == 1 ? 12 : _startMonth.month - 1,
          1);

      final previousSummary = await db.query(
        'monthly_summary',
        where: 'month = ? AND year = ?',
        whereArgs: [beforeStartMonth.month, beforeStartMonth.year],
      );

      double runningPreviousBalance = previousSummary.isNotEmpty
          ? previousSummary.first['ending_balance'] as double
          : 0.0;

      int updatedMonthsCount = 0;

      // Process each month from start month to current month
      while (processingMonth.isBefore(currentMonth) ||
          processingMonth.isAtSameMomentAs(currentMonth)) {
        try {
          // Get detailed data for this specific month
          final monthData = await _databaseService.getDetailedMonthlySummary(
              processingMonth.year, processingMonth.month);

          final double totalIncome = monthData['totalIncome'] as double;
          final double totalExpenses = monthData['totalExpenses'] as double;
          final double totalBalance = totalIncome + runningPreviousBalance;
          final double endingBalance = totalBalance - totalExpenses;

          // Insert or update monthly summary for this month
          await db.insert(
            'monthly_summary',
            {
              'month': processingMonth.month,
              'year': processingMonth.year,
              'event_income': jsonEncode(monthData['eventIncome']),
              'expense_by_description':
                  jsonEncode(monthData['expenseByDescription']),
              'total_income': totalIncome,
              'previous_balance': runningPreviousBalance,
              'total_balance': totalBalance,
              'total_expenses': totalExpenses,
              'ending_balance': endingBalance,
              'last_updated': DateTime.now().toIso8601String(),
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );

          if (kDebugMode) {
            developer.log(
                'Updated summary for ${processingMonth.month}/${processingMonth.year}: '
                'Previous: ₹${runningPreviousBalance.toStringAsFixed(2)}, '
                'Income: ₹${totalIncome.toStringAsFixed(2)}, '
                'Expenses: ₹${totalExpenses.toStringAsFixed(2)}, '
                'Ending: ₹${endingBalance.toStringAsFixed(2)}',
                name: 'MonthlyReportScreen');
          }

          // Update running balance for next month
          runningPreviousBalance = endingBalance;
          updatedMonthsCount++;
        } catch (monthError) {
          if (kDebugMode) {
            developer.log(
                'Error updating month ${processingMonth.month}/${processingMonth.year}: $monthError',
                name: 'MonthlyReportScreen');
          }
          // Continue with next month even if this one fails
        }

        // Move to next month
        if (processingMonth.month == 12) {
          processingMonth = DateTime(processingMonth.year + 1, 1, 1);
        } else {
          processingMonth =
              DateTime(processingMonth.year, processingMonth.month + 1, 1);
        }
      }

      // Refresh the current display data
      await _fetchMonthlyData();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
                'Successfully updated $updatedMonthsCount monthly summaries from '
                '${DateFormat('MMM yyyy').format(DateTime(_startMonth.year, _startMonth.month))} '
                'to ${DateFormat('MMM yyyy').format(currentMonth)}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (kDebugMode)
        developer.log('Error updating monthly summaries: $e',
            name: 'MonthlyReportScreen');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating summaries: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _printMonthlyReport() async {
    if (_monthlyData == null) return;
    final filePath = await generateMonthlyReportHtml(
      month: _monthlyData!.month,
      year: _monthlyData!.year,
      previousBalance: _monthlyData!.previousBalance,
      eventIncome: _monthlyData!.eventIncome,
      expenseByDescription: _monthlyData!.expenseByDescription,
      totalIncome: _monthlyData!.totalIncome,
      totalExpenses: _monthlyData!.totalExpenses,
      totalBalance: _monthlyData!.totalBalance,
      endingBalance: _monthlyData!.endingBalance,
      netDifference: _monthlyData!.netDifference,
    );
    await openHtmlInBrowser(filePath);
  }

  Future<void> _selectDateRange(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime startDate = DateTime(_startMonth.year, _startMonth.month, 1);
    final DateTime endDate = DateTime(_endMonth.year, _endMonth.month,
        DateTime(_endMonth.year, _endMonth.month + 1, 0).day);

    // Ensure the end date doesn't exceed today's date
    final DateTime safeEndDate = endDate.isAfter(now) ? now : endDate;

    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: startDate,
        end: safeEndDate,
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Colors.indigo,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final DateTime newStartMonth =
          DateTime(picked.start.year, picked.start.month, 1);
      final DateTime newEndMonth =
          DateTime(picked.end.year, picked.end.month, 1);

      if (newStartMonth != DateTime(_startMonth.year, _startMonth.month, 1) ||
          newEndMonth != DateTime(_endMonth.year, _endMonth.month, 1)) {
        // Show confirmation dialog before applying the change
        final bool? confirm = await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            String rangeText;
            if (newStartMonth.isAtSameMomentAs(newEndMonth)) {
              rangeText = DateFormat('MMMM yyyy').format(newStartMonth);
            } else {
              rangeText =
                  '${DateFormat('MMM yyyy').format(newStartMonth)} - ${DateFormat('MMM yyyy').format(newEndMonth)}';
            }

            return AlertDialog(
              title: Text(
                'Change Date Range',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                ),
              ),
              content: Text(
                'Do you want to change the report to $rangeText?',
                style: GoogleFonts.poppins(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.poppins(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    'Apply',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            );
          },
        );

        if (confirm == true) {
          setState(() {
            _startMonth = newStartMonth;
            _endMonth = newEndMonth;
          });
          _fetchMonthlyData();

          if (mounted) {
            String rangeText;
            if (newStartMonth.isAtSameMomentAs(newEndMonth)) {
              rangeText = DateFormat('MMMM yyyy').format(newStartMonth);
            } else {
              rangeText =
                  '${DateFormat('MMM yyyy').format(newStartMonth)} - ${DateFormat('MMM yyyy').format(newEndMonth)}';
            }

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Report updated to $rangeText',
                  style: GoogleFonts.poppins(),
                ),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_monthlyData == null) {
      return const Center(child: Text('No data available'));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _startMonth.isAtSameMomentAs(_endMonth)
                    ? 'Report for: ${DateFormat('MMMM yyyy').format(_startMonth)}'
                    : 'Report for: ${DateFormat('MMM yyyy').format(_startMonth)} - ${DateFormat('MMM yyyy').format(_endMonth)}',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Row(
                children: [
                  ElevatedButton.icon(
                    icon: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ))
                        : const Icon(Icons.update),
                    label: Text(
                        _isLoading ? 'Updating...' : 'Update Monthly Summary'),
                    onPressed: _isLoading ? null : _updateMonthlySummary,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.date_range, size: 18),
                    label: const Text('Select Date Range'),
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
                    onPressed: _printMonthlyReport,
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
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Monthly Transactions',
                          style: GoogleFonts.poppins(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.indigo,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildCombinedTransactionsTable(),
                        const SizedBox(height: 20),

                        // Income and Expenses summaries
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Income Summary (Left side)
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Income Summary',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.indigo,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _buildSummaryRow(
                                      'Previous Balance',
                                      _monthlyData!.previousBalance,
                                      Colors.blue),
                                  const SizedBox(height: 8),
                                  _buildSummaryRow('Total Income',
                                      _monthlyData!.totalIncome, Colors.green),
                                  const Divider(),
                                  _buildSummaryRow(
                                      'Net Income',
                                      _monthlyData!.totalIncome +
                                          _monthlyData!.previousBalance,
                                      Colors.teal),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Expense Summary (Right side)
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Expense Summary',
                                    style: GoogleFonts.poppins(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.indigo,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _buildSummaryRow('Total Expenses',
                                      _monthlyData!.totalExpenses, Colors.red),
                                  const Divider(),
                                  _buildSummaryRow(
                                      'Ending Balance',
                                      _monthlyData!.endingBalance,
                                      _monthlyData!.endingBalance >= 0
                                          ? Colors.teal
                                          : Colors.orange),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCombinedTransactionsTable() {
    // Create lists of income and expense entries
    final List<MapEntry<String, double>> incomeEntries =
        _monthlyData!.eventIncome.entries.toList();

    // Sort entries alphabetically
    incomeEntries.sort((a, b) => a.key.compareTo(b.key));

    final List<MapEntry<String, double>> expenseEntries =
        _monthlyData!.expenseByDescription.entries.toList();

    // Determine the maximum number of rows needed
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
                // Create rows with income on left, expenses on right
                for (int i = 0; i < maxRows; i++)
                  DataRow(
                    cells: [
                      // Income Event (left side)
                      DataCell(i < incomeEntries.length
                          ? Text(incomeEntries[i].key)
                          : const Text('')),
                      // Income Amount
                      DataCell(i < incomeEntries.length
                          ? Text(
                              '₹${incomeEntries[i].value.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.green,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : const Text('')),
                      // Expense Description (right side)
                      DataCell(i < expenseEntries.length
                          ? Text(expenseEntries[i].key)
                          : const Text('')),
                      // Expense Amount
                      DataCell(i < expenseEntries.length
                          ? Text(
                              '₹${expenseEntries[i].value.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : const Text('')),
                    ],
                  ),

                // Summary row
                DataRow(
                  color: WidgetStateProperty.all(Colors.grey.shade200),
                  cells: [
                    const DataCell(
                      Text(
                        'TOTAL',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DataCell(
                      Text(
                        '₹${_monthlyData!.totalIncome.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const DataCell(
                      Text(
                        'TOTAL',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    DataCell(
                      Text(
                        '₹${_monthlyData!.totalExpenses.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),

                // Net Difference row
                DataRow(
                  color: WidgetStateProperty.all(Colors.indigo.shade50),
                  cells: [
                    const DataCell(
                      Text(
                        'NET DIFFERENCE:',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    const DataCell(Text('')),
                    const DataCell(Text('')),
                    DataCell(
                      Text(
                        '₹${_monthlyData!.netDifference.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: _monthlyData!.netDifference >= 0
                              ? Colors.blue.shade700
                              : Colors.orange.shade700,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSummaryRow(String label, double amount, Color color) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        Text(
          '₹${amount.toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }
}
