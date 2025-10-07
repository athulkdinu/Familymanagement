import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/database_service.dart';
import '../services/printing/payment_report_print_service.dart';
import 'dart:developer' as developer;
import 'dart:io';
import 'package:excel/excel.dart' as excel;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';

class EventDetailScreen extends StatefulWidget {
  final int eventId;

  const EventDetailScreen({super.key, required this.eventId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  final DatabaseService _databaseService = DatabaseService();
  bool _isLoading = true;
  Event? _event;
  List<Map<String, dynamic>> _paidFamilies = [];
  List<Map<String, dynamic>> _unpaidFamilies = [];
  int _totalFamilies = 0;
  int _paidFamiliesCount = 0;
  double _totalCollected = 0;
  double _totalPending = 0;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedUnit;
  List<String> _availableUnits = [];
  List<Map<String, dynamic>> _filteredPaidFamilies = [];
  List<Map<String, dynamic>> _filteredUnpaidFamilies = [];

  @override
  void initState() {
    super.initState();
    _loadEventDetails();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadEventDetails() async {
    setState(() => _isLoading = true);

    try {
      // Get event details
      final db = await _databaseService.database;
      final eventMaps = await db.query(
        'events',
        where: 'event_id = ?',
        whereArgs: [widget.eventId],
      );

      if (eventMaps.isEmpty) {
        throw Exception('Event not found');
      }

      _event = Event.fromMap(eventMaps.first);

      // Check if it's a common receipt event
      if (_event!.isCommonReceiptEvent) {
        // For common receipt events, get ALL payments from common_receipt table
        final payments = await db.rawQuery('''
          SELECT cr.*, f.head_name, cr.payer_name, cr.amount, f.unit
          FROM common_receipt cr
          LEFT JOIN family f ON cr.family_id = f.family_id
          WHERE cr.event_name = ?
          ORDER BY cr.payer_name
        ''', [_event!.eventName]);

        _totalFamilies = payments.length;
        _paidFamilies = payments
            .map((payment) => {
                  'family_id': payment['family_id'] ?? 0,
                  'head_name': payment['head_name'] ??
                      payment['payer_name'] ??
                      'Unknown',
                  'payer_name': payment['payer_name'] ?? 'Unknown',
                  'amount': payment['amount'],
                  'remaining': 0.0,
                  'unit': payment['unit'] ?? 'Unknown',
                })
            .toList();
        _unpaidFamilies = [];
        _paidFamiliesCount = _paidFamilies.length;
        _totalCollected = _paidFamilies.fold(
            0.0, (sum, payment) => sum + (payment['amount'] as double));
        _totalPending = 0.0;

        // Extract unique units
        _availableUnits = _paidFamilies
            .map((f) => f['unit'] as String)
            .toSet()
            .toList()
          ..sort();
        _availableUnits.insert(0, 'All Units');
      } else {
        // For regular member events, get event assignments with family details
        final assignments = await db.rawQuery('''
          SELECT ea.*, f.head_name, ea.remaining, f.unit
          FROM event_assignment ea
          JOIN family f ON ea.family_id = f.family_id
          WHERE ea.event_id = ?
          ORDER BY f.head_name
        ''', [widget.eventId]);

        // Calculate statistics
        _totalFamilies = assignments.length;
        final costPerFamily = _event?.costPerFamily ?? 0;

        // Paid families: those who have paid something (remaining < costPerFamily)
        _paidFamilies = assignments
            .where((a) => (a['remaining'] as double) < costPerFamily)
            .toList();

        // Unpaid families: those who haven't paid anything (remaining == costPerFamily)
        _unpaidFamilies = assignments
            .where((a) => (a['remaining'] as double) >= costPerFamily)
            .toList();

        _paidFamiliesCount = _paidFamilies.length;
        _totalCollected = assignments.fold(
            0.0, (sum, a) => sum + costPerFamily - (a['remaining'] as double));
        _totalPending =
            assignments.fold(0.0, (sum, a) => sum + (a['remaining'] as double));

        // Extract unique units
        _availableUnits = assignments
            .map((a) => a['unit'] as String)
            .toSet()
            .toList()
          ..sort();
        _availableUnits.insert(0, 'All Units');
      }

      // Initialize filtered lists
      _filteredPaidFamilies = _paidFamilies;
      _filteredUnpaidFamilies = _unpaidFamilies;

      setState(() {
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      developer.log('Error loading event details',
          name: 'EventDetailScreen', error: e, stackTrace: stackTrace);
      if (kDebugMode) {
        developer.log('ERROR: Failed to load event details: $e',
            name: 'EventDetailScreen');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  void _filterByUnit(String? unit) {
    setState(() {
      _selectedUnit = unit;
      if (unit == null || unit == 'All Units') {
        _filteredPaidFamilies = _paidFamilies;
        _filteredUnpaidFamilies = _unpaidFamilies;
      } else {
        _filteredPaidFamilies =
            _paidFamilies.where((family) => family['unit'] == unit).toList();
        _filteredUnpaidFamilies =
            _unpaidFamilies.where((family) => family['unit'] == unit).toList();
      }
    });
  }

  void _filterFamilies(String query) {
    setState(() {
      _searchQuery = query.toLowerCase();
    });
  }

  List<Map<String, dynamic>> _getFilteredFamilies(
      List<Map<String, dynamic>> families) {
    if (_searchQuery.isEmpty) {
      return families;
    }
    return families
        .where((family) =>
            family['head_name']
                .toString()
                .toLowerCase()
                .contains(_searchQuery) ||
            (family['payer_name']
                    ?.toString()
                    .toLowerCase()
                    .contains(_searchQuery) ??
                false))
        .toList();
  }

  void _showExportDialog() {
    bool includePaid = true;
    bool includeUnpaid = true;

    showDialog(
      context: context,
      builder: (BuildContext context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Export Payment Report'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Choose the export format:'),
              const SizedBox(height: 16),
              const Text('Include in export:'),
              const SizedBox(height: 8),
              Row(
                children: [
                  Checkbox(
                    value: includePaid,
                    onChanged: (value) {
                      setState(() => includePaid = value ?? true);
                    },
                    activeColor: Colors.green,
                  ),
                  const Text('Paid/Partial Payments'),
                ],
              ),
              Row(
                children: [
                  Checkbox(
                    value: includeUnpaid,
                    onChanged: (value) {
                      setState(() => includeUnpaid = value ?? true);
                    },
                    activeColor: Colors.orange,
                  ),
                  const Text('Not Paid'),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                if (includePaid || includeUnpaid) {
                  _exportToExcel(
                    includePaid: includePaid,
                    includeUnpaid: includeUnpaid,
                    filteredPaid: _filteredPaidFamilies,
                    filteredUnpaid: _filteredUnpaidFamilies,
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Please select at least one payment status to export'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.table_chart, color: Colors.green.shade700),
                  const SizedBox(width: 8),
                  const Text('Excel'),
                ],
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                if (includePaid || includeUnpaid) {
                  _exportToPDF(
                    includePaid: includePaid,
                    includeUnpaid: includeUnpaid,
                    filteredPaid: _filteredPaidFamilies,
                    filteredUnpaid: _filteredUnpaidFamilies,
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                          'Please select at least one payment status to export'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.picture_as_pdf, color: Colors.red.shade700),
                  const SizedBox(width: 8),
                  const Text('PDF'),
                ],
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportToExcel({
    required bool includePaid,
    required bool includeUnpaid,
    required List<Map<String, dynamic>> filteredPaid,
    required List<Map<String, dynamic>> filteredUnpaid,
  }) async {
    try {
      final excelFile = excel.Excel.createExcel();
      final sheet = excelFile['Payment Report'];

      // Add headers
      final headers = [
        'Family ID',
        'Family Head',
        'Unit',
        'Payment Status',
        'Amount Due',
        'Amount Paid',
        'Remaining Amount'
      ];

      for (int i = 0; i < headers.length; i++) {
        final cell = sheet.cell(
            excel.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        cell.value = excel.TextCellValue(headers[i]);
        cell.cellStyle = excel.CellStyle(bold: true);
      }

      int rowIndex = 1;
      final costPerFamily = _event?.costPerFamily ?? 0;

      // Calculate summary data based on selected statuses
      double selectedTotalCollected = 0;
      double selectedTotalPending = 0;
      int selectedTotalFamilies = 0;

      // Add paid families if selected
      if (includePaid) {
        for (final family in filteredPaid) {
          if (_event?.isCommonReceiptEvent == true) {
            // For common events, show actual payment amounts
            final amount = family['amount'] as double;
            final payerName = family['payer_name'] ?? family['head_name'];

            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 0, rowIndex: rowIndex))
                .value = excel.TextCellValue((family['family_id'] == null ||
                    family['family_id'] == 0)
                ? 'N/A'
                : family['family_id'].toString());
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 1, rowIndex: rowIndex))
                .value = excel.TextCellValue(payerName.toString());
            sheet
                    .cell(excel.CellIndex.indexByColumnRow(
                        columnIndex: 2, rowIndex: rowIndex))
                    .value =
                excel.TextCellValue(family['unit']?.toString() ?? 'Unknown');
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 3, rowIndex: rowIndex))
                .value = excel.TextCellValue('Paid');
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 4, rowIndex: rowIndex))
                .value = excel.DoubleCellValue(amount);
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 5, rowIndex: rowIndex))
                .value = excel.DoubleCellValue(amount);
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 6, rowIndex: rowIndex))
                .value = excel.DoubleCellValue(0.0);

            selectedTotalCollected += amount;
            selectedTotalFamilies++;
          } else {
            // For member events, show cost per family logic
            final remaining = family['remaining'] as double;
            final paidAmount = costPerFamily - remaining;
            final status = remaining == 0 ? 'Fully Paid' : 'Partially Paid';

            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 0, rowIndex: rowIndex))
                .value = excel.TextCellValue(family['family_id'].toString());
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 1, rowIndex: rowIndex))
                .value = excel.TextCellValue(family['head_name'].toString());
            sheet
                    .cell(excel.CellIndex.indexByColumnRow(
                        columnIndex: 2, rowIndex: rowIndex))
                    .value =
                excel.TextCellValue(family['unit']?.toString() ?? 'Unknown');
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 3, rowIndex: rowIndex))
                .value = excel.TextCellValue(status);
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 4, rowIndex: rowIndex))
                .value = excel.DoubleCellValue(costPerFamily);
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 5, rowIndex: rowIndex))
                .value = excel.DoubleCellValue(paidAmount);
            sheet
                .cell(excel.CellIndex.indexByColumnRow(
                    columnIndex: 6, rowIndex: rowIndex))
                .value = excel.DoubleCellValue(remaining);

            selectedTotalCollected += paidAmount;
            selectedTotalPending += remaining;
            selectedTotalFamilies++;
          }
          rowIndex++;
        }
      }

      // Add unpaid families if selected (only for member events)
      if (includeUnpaid && _event?.isCommonReceiptEvent != true) {
        for (final family in filteredUnpaid) {
          final remaining = family['remaining'] as double;

          sheet
              .cell(excel.CellIndex.indexByColumnRow(
                  columnIndex: 0, rowIndex: rowIndex))
              .value = excel.TextCellValue(family['family_id'].toString());
          sheet
              .cell(excel.CellIndex.indexByColumnRow(
                  columnIndex: 1, rowIndex: rowIndex))
              .value = excel.TextCellValue(family['head_name'].toString());
          sheet
                  .cell(excel.CellIndex.indexByColumnRow(
                      columnIndex: 2, rowIndex: rowIndex))
                  .value =
              excel.TextCellValue(family['unit']?.toString() ?? 'Unknown');
          sheet
              .cell(excel.CellIndex.indexByColumnRow(
                  columnIndex: 3, rowIndex: rowIndex))
              .value = excel.TextCellValue('Not Paid');
          sheet
              .cell(excel.CellIndex.indexByColumnRow(
                  columnIndex: 4, rowIndex: rowIndex))
              .value = excel.DoubleCellValue(costPerFamily);
          sheet
              .cell(excel.CellIndex.indexByColumnRow(
                  columnIndex: 5, rowIndex: rowIndex))
              .value = excel.DoubleCellValue(0.0);
          sheet
              .cell(excel.CellIndex.indexByColumnRow(
                  columnIndex: 6, rowIndex: rowIndex))
              .value = excel.DoubleCellValue(remaining);

          selectedTotalPending += remaining;
          selectedTotalFamilies++;
          rowIndex++;
        }
      }

      // Add summary section
      rowIndex += 2; // Add some space before summary

      // Add summary headers
      final summaryHeaders = ['Summary', 'Value'];
      for (int i = 0; i < summaryHeaders.length; i++) {
        final cell = sheet.cell(excel.CellIndex.indexByColumnRow(
            columnIndex: i, rowIndex: rowIndex));
        cell.value = excel.TextCellValue(summaryHeaders[i]);
        cell.cellStyle = excel.CellStyle(bold: true);
      }
      rowIndex++;

      // Add summary rows
      final summaryData = [
        ['Event Name', _event?.eventName ?? ''],
        [
          'Event Date',
          DateFormat('dd MMMM yyyy').format(_event?.eventDate ?? DateTime.now())
        ],
        [
          'Selected Payment Status',
          '${includePaid ? "Paid/Partial" : ""}${includePaid && includeUnpaid ? " & " : ""}${includeUnpaid ? "Not Paid" : ""}'
        ],
        ['Selected Unit', _selectedUnit ?? 'All Units'],
        ['Total Families Selected', selectedTotalFamilies.toString()],
      ];

      if (_event?.isCommonReceiptEvent == true) {
        summaryData.add([
          'Total Amount Collected',
          '₹${selectedTotalCollected.toStringAsFixed(2)}'
        ]);
      } else {
        summaryData.addAll([
          ['Cost Per Family', '₹${costPerFamily.toStringAsFixed(2)}'],
          [
            'Total Amount Collected',
            '₹${selectedTotalCollected.toStringAsFixed(2)}'
          ],
          [
            'Total Amount Pending',
            '₹${selectedTotalPending.toStringAsFixed(2)}'
          ],
        ]);
      }

      for (final row in summaryData) {
        sheet
            .cell(excel.CellIndex.indexByColumnRow(
                columnIndex: 0, rowIndex: rowIndex))
            .value = excel.TextCellValue(row[0]);
        sheet
            .cell(excel.CellIndex.indexByColumnRow(
                columnIndex: 1, rowIndex: rowIndex))
            .value = excel.TextCellValue(row[1]);
        rowIndex++;
      }

      // Save file
      final directory = await getApplicationDocumentsDirectory();
      final eventType = _event?.isCommonReceiptEvent == true
          ? 'common_receipts'
          : 'payment_report';
      final statusType = includePaid && includeUnpaid
          ? 'all'
          : includePaid
              ? 'paid'
              : 'unpaid';
      final unitStr = _selectedUnit == null || _selectedUnit == 'All Units'
          ? 'all_units'
          : _selectedUnit!.toLowerCase().replaceAll(' ', '_');
      final fileName =
          '${eventType}_${_event?.eventName.replaceAll(' ', '_')}_${statusType}_${unitStr}_${DateTime.now().millisecondsSinceEpoch}.xlsx';
      final file = File('${directory.path}/$fileName');

      final bytes = excelFile.encode();
      if (bytes != null) {
        await file.writeAsBytes(bytes);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(_event?.isCommonReceiptEvent == true
                  ? 'Common receipts Excel file saved: $fileName'
                  : 'Payment report Excel file saved: $fileName'),
              backgroundColor: Colors.green,
              action: SnackBarAction(
                label: 'Open Folder',
                onPressed: () async {
                  await launchUrl(Uri.file(directory.path));
                },
              ),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error creating Excel file: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _exportToPDF({
    required bool includePaid,
    required bool includeUnpaid,
    required List<Map<String, dynamic>> filteredPaid,
    required List<Map<String, dynamic>> filteredUnpaid,
  }) async {
    try {
      // Calculate summary data based on selected statuses
      double selectedTotalCollected = 0;
      double selectedTotalPending = 0;
      int selectedTotalFamilies = 0;

      if (includePaid) {
        selectedTotalFamilies += filteredPaid.length;
        if (_event?.isCommonReceiptEvent == true) {
          selectedTotalCollected = filteredPaid.fold(
              0.0, (sum, payment) => sum + (payment['amount'] as double));
        } else {
          final costPerFamily = _event?.costPerFamily ?? 0;
          selectedTotalCollected = filteredPaid.fold(
              0.0,
              (sum, family) =>
                  sum + (costPerFamily - (family['remaining'] as double)));
          selectedTotalPending = filteredPaid.fold(
              0.0, (sum, family) => sum + (family['remaining'] as double));
        }
      }

      if (includeUnpaid && _event?.isCommonReceiptEvent != true) {
        selectedTotalFamilies += filteredUnpaid.length;
        selectedTotalPending += filteredUnpaid.fold(
            0.0, (sum, family) => sum + (family['remaining'] as double));
      }

      final filePath = await generatePaymentReportHtml(
        eventName: _event?.eventName ?? '',
        eventDate: _event?.eventDate ?? DateTime.now(),
        costPerFamily: _event?.costPerFamily ?? 0,
        paidFamilies: includePaid ? filteredPaid : [],
        unpaidFamilies: includeUnpaid && _event?.isCommonReceiptEvent != true
            ? filteredUnpaid
            : [],
        totalCollected: selectedTotalCollected,
        totalPending: selectedTotalPending,
        totalFamilies: selectedTotalFamilies,
        isCommonEvent: _event?.isCommonReceiptEvent ?? false,
        selectedStatus:
            '${includePaid ? "Paid/Partial" : ""}${includePaid && includeUnpaid ? " & " : ""}${includeUnpaid ? "Not Paid" : ""}${_selectedUnit != null && _selectedUnit != 'All Units' ? " (${_selectedUnit})" : ""}',
      );

      await openPaymentReportInBrowser(filePath);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_event?.isCommonReceiptEvent == true
                ? 'Common receipts report opened in browser for PDF printing'
                : 'Payment report opened in browser for PDF printing'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating PDF report: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_event?.eventName ?? 'Event Details'),
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            tooltip: 'Go to Dashboard',
            onPressed: () {
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _buildEventSummary(),
                _buildSearchBar(),
                _buildPaymentStatusView(),
              ],
            ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _filterFamilies,
              decoration: InputDecoration(
                hintText: 'Search families...',
                prefixIcon: const Icon(Icons.search, color: Colors.red),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _filterFamilies('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.red.shade300),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: DropdownButton<String>(
              value: _selectedUnit,
              hint: const Text('Filter by Unit'),
              underline: const SizedBox(),
              items: _availableUnits.map((String unit) {
                return DropdownMenuItem<String>(
                  value: unit,
                  child: Text(unit),
                );
              }).toList(),
              onChanged: _filterByUnit,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventSummary() {
    if (_event == null) return const SizedBox();

    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _event!.eventName,
              style: GoogleFonts.poppins(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.red.shade800,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_today, color: Colors.red, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Date: ${DateFormat('dd MMMM yyyy').format(_event!.eventDate)}',
                  style: GoogleFonts.poppins(fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                    _event!.isCommonReceiptEvent
                        ? Icons.receipt
                        : Icons.person_outline,
                    color: Colors.blue,
                    size: 20),
                const SizedBox(width: 8),
                Text(
                  _event!.isCommonReceiptEvent
                      ? 'Total Payments: $_totalFamilies'
                      : 'Families: $_totalFamilies',
                  style: GoogleFonts.poppins(fontSize: 15),
                ),
              ],
            ),
            if (!_event!.isCommonReceiptEvent) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.attach_money, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Cost Per Family: ₹${_event!.costPerFamily.toStringAsFixed(2)}',
                    style: GoogleFonts.poppins(fontSize: 15),
                  ),
                ],
              ),
            ],
            const Divider(height: 24),
            if (_event!.isCommonReceiptEvent) ...[
              // For common events, show only collection summary
              Text(
                'Collection Summary',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.account_balance_wallet,
                        color: Colors.green.shade600, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Amount Collected',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade700,
                            ),
                          ),
                          Text(
                            '₹${_totalCollected.toStringAsFixed(2)}',
                            style: GoogleFonts.poppins(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.green.shade600,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '$_paidFamiliesCount Payments',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              // For member events, show payment status with progress bar
              Text(
                'Payment Status',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 12),
              _buildProgressBar(),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildStatusCard(
                    'Paid/Partial',
                    '$_paidFamiliesCount',
                    '₹${_totalCollected.toStringAsFixed(2)}',
                    Colors.green.shade100,
                    Colors.green,
                  ),
                  _buildStatusCard(
                    'Not Paid',
                    '${_totalFamilies - _paidFamiliesCount}',
                    '₹${_totalPending.toStringAsFixed(2)}',
                    Colors.orange.shade100,
                    Colors.orange,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    final double progress =
        _totalFamilies > 0 ? _paidFamiliesCount / _totalFamilies : 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${(progress * 100).toInt()}% Collected',
          style: GoogleFonts.poppins(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: progress,
            backgroundColor: Colors.grey.shade200,
            color: progress < 0.5 ? Colors.orange : Colors.green,
            minHeight: 10,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusCard(String title, String count, String amount,
      Color bgColor, Color textColor) {
    return Expanded(
      child: Card(
        color: bgColor,
        margin: const EdgeInsets.symmetric(horizontal: 4),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                count,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                amount,
                style: TextStyle(
                  fontSize: 14,
                  color: textColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentStatusView() {
    final filteredPaid = _getFilteredFamilies(_filteredPaidFamilies);
    final filteredUnpaid = _getFilteredFamilies(_filteredUnpaidFamilies);

    final bool noResults = filteredPaid.isEmpty &&
        filteredUnpaid.isEmpty &&
        _searchQuery.isNotEmpty;

    if (noResults) {
      return Expanded(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.search_off,
                size: 64,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 16),
              Text(
                'No families found matching "${_searchController.text}"',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // For common events, show only paid families
    if (_event?.isCommonReceiptEvent == true) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Payment Details',
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.receipt, color: Colors.green),
                          const SizedBox(width: 8),
                          Text(
                            'Payments Received (${filteredPaid.length})',
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade800,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            onPressed: _showExportDialog,
                            icon: const Icon(Icons.download),
                            tooltip: 'Export Payment Report',
                            color: Colors.blue.shade600,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: filteredPaid.isEmpty && _searchQuery.isEmpty
                          ? Center(
                              child: Text(
                                'No payments received yet',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(8),
                              itemCount: filteredPaid.length,
                              itemBuilder: (context, index) {
                                final payment = filteredPaid[index];
                                return _buildCommonEventPaymentCard(payment);
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    // For regular member events, show both paid and unpaid
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Family Payment Status',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Paid Families Column
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: Colors.green.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle, color: Colors.green),
                            const SizedBox(width: 8),
                            Text(
                              'Paid/Partial (${filteredPaid.length})',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                color: Colors.green.shade800,
                              ),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: _showExportDialog,
                              icon: const Icon(Icons.download),
                              tooltip: 'Export Payment Report',
                              color: Colors.blue.shade600,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: filteredPaid.isEmpty && _searchQuery.isEmpty
                            ? Center(
                                child: Text(
                                  'No payments received yet',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(8),
                                itemCount: filteredPaid.length,
                                itemBuilder: (context, index) {
                                  final family = filteredPaid[index];
                                  return _buildFamilyCard(family, true);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
                // Unpaid Families Column
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade100,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.pending_actions,
                                color: Colors.orange),
                            const SizedBox(width: 8),
                            Text(
                              'Not Paid (${filteredUnpaid.length})',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                color: Colors.orange.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: filteredUnpaid.isEmpty && _searchQuery.isEmpty
                            ? Center(
                                child: Text(
                                  'All families have made payments!',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(8),
                                itemCount: filteredUnpaid.length,
                                itemBuilder: (context, index) {
                                  final family = filteredUnpaid[index];
                                  return _buildFamilyCard(family, false);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommonEventPaymentCard(Map<String, dynamic> payment) {
    final double amount = payment['amount'] as double;
    final String payerName =
        payment['payer_name'] ?? payment['head_name'] ?? 'Unknown';

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              Colors.green.shade50,
              Colors.green.shade100,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green.shade100,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.receipt_long,
                  color: Colors.green.shade700,
                  size: 20,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      payerName,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.grey.shade800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      payment['family_id'] == null || payment['family_id'] == 0
                          ? 'Non-registered Individual'
                          : 'Family ID: ${payment['family_id']} • Unit: ${payment['unit'] ?? 'Unknown'}',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.green.shade600,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '₹${amount.toStringAsFixed(2)}',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFamilyCard(Map<String, dynamic> family, bool isPaid) {
    final double remaining = family['remaining'] as double;
    final double costPerFamily = _event?.costPerFamily ?? 0;
    final double paidAmount = costPerFamily - remaining;
    final bool isFullyPaid = remaining == 0;

    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: isPaid
                      ? (isFullyPaid
                          ? Colors.green.shade100
                          : Colors.blue.shade100)
                      : Colors.orange.shade100,
                  child: Icon(
                    isPaid
                        ? (isFullyPaid
                            ? Icons.check_circle
                            : Icons.hourglass_bottom)
                        : Icons.pending_actions,
                    color: isPaid
                        ? (isFullyPaid ? Colors.green : Colors.blue)
                        : Colors.orange,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    family['head_name'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'ID: ${family['family_id']} • Unit: ${family['unit'] ?? 'Unknown'}',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            if (isPaid) ...[
              if (isFullyPaid)
                Text(
                  'Fully Paid: ₹${costPerFamily.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Paid: ₹${paidAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade700,
                      ),
                    ),
                    Text(
                      'Remaining: ₹${remaining.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.orange.shade600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
            ] else
              Text(
                'Due: ₹${remaining.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.orange.shade700,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
