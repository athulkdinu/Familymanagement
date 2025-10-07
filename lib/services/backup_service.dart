import 'dart:io';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:family_manager/services/database_service.dart';
import 'package:family_manager/services/log_service.dart';
import 'dart:developer' as developer;
import 'package:sqflite/sqflite.dart';

class BackupService {
  final DatabaseService _databaseService = DatabaseService();
  final LogService _logService = LogService();

  // List of all tables to backup - made static const for better performance
  static const List<String> _tablesToBackup = [
    'family',
    'member',
    'events',
    'event_assignment',
    'common_receipt',
    'member_receipts',
    'expenses',
    'daily_summary',
    'monthly_summary',
    'bank_monthly',
    'bank_monthly_coop',
    'office_bearers',
    'log',
    'convert_history',
  ];

  // Export database to Excel
  Future<String?> exportDatabaseToExcel() async {
    try {
      developer.log('Starting database export to Excel', name: 'BackupService');
      _logService.log('Starting database export to Excel',
          name: 'BackupService');

      // Create a new Excel file
      final excel = Excel.createExcel();

      // Get database instance
      final db = await _databaseService.database;

      // Delete the default sheet
      excel.delete('Sheet1');

      // Export each table as a separate sheet
      for (final tableName in _tablesToBackup) {
        developer.log('Exporting table: $tableName', name: 'BackupService');

        // Create a new sheet for the table
        final sheet = excel[tableName];

        // Get all data from the table
        final List<Map<String, dynamic>> data = await db.query(tableName);

        if (data.isEmpty) {
          developer.log('Table $tableName is empty, creating header row only',
              name: 'BackupService');

          // Get table structure
          final List<Map<String, dynamic>> tableInfo =
              await db.rawQuery("PRAGMA table_info($tableName)");

          // If there's structure info, create headers
          if (tableInfo.isNotEmpty) {
            // Add header row with column names
            final List<String> columns =
                tableInfo.map((col) => col['name'] as String).toList();

            // Write header row
            for (int i = 0; i < columns.length; i++) {
              sheet
                  .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
                  .value = TextCellValue(columns[i]);
            }
          }

          continue; // Skip to next table
        }

        // Get column names from the first row
        final List<String> columns = data.first.keys.toList();

        // Add header row
        for (int i = 0; i < columns.length; i++) {
          sheet
              .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0))
              .value = TextCellValue(columns[i]);
        }

        // Add data rows
        for (int rowIndex = 0; rowIndex < data.length; rowIndex++) {
          final row = data[rowIndex];

          for (int colIndex = 0; colIndex < columns.length; colIndex++) {
            final colName = columns[colIndex];
            final value = row[colName];

            // Convert value based on its type
            if (value == null) {
              sheet
                  .cell(CellIndex.indexByColumnRow(
                      columnIndex: colIndex, rowIndex: rowIndex + 1))
                  .value = null;
            } else if (value is int) {
              sheet
                  .cell(CellIndex.indexByColumnRow(
                      columnIndex: colIndex, rowIndex: rowIndex + 1))
                  .value = IntCellValue(value);
            } else if (value is double) {
              sheet
                  .cell(CellIndex.indexByColumnRow(
                      columnIndex: colIndex, rowIndex: rowIndex + 1))
                  .value = DoubleCellValue(value);
            } else {
              sheet
                  .cell(CellIndex.indexByColumnRow(
                      columnIndex: colIndex, rowIndex: rowIndex + 1))
                  .value = TextCellValue(value.toString());
            }
          }
        }
      }

      // Ask user to choose save location
      final result = await FilePicker.platform.saveFile(
        dialogTitle: 'Save Database Backup',
        fileName:
            'family_manager_backup_${DateTime.now().toString().replaceAll(':', '-').replaceAll(' ', '_').substring(0, 19)}.xlsx',
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
      );

      if (result == null) {
        developer.log('User cancelled the save dialog', name: 'BackupService');
        return null;
      }

      // Save the Excel file
      final bytes = excel.save();
      if (bytes != null) {
        final file = File(result);
        await file.writeAsBytes(bytes);
        developer.log('Excel file saved at: $result', name: 'BackupService');
        _logService.log('Excel file saved at: $result', name: 'BackupService');

        // Log the backup operation to the database log table
        try {
          final db = await _databaseService.database;
          await db.insert('log', {
            'date': DateTime.now().toIso8601String(),
            'action': 'Database Backup Created',
            'details': 'Excel backup file created successfully at: $result',
            'user_id': null,
          });
        } catch (e) {
          developer.log('Failed to log backup operation: $e',
              name: 'BackupService');
        }

        return result;
      } else {
        developer.log('Failed to generate Excel content',
            name: 'BackupService');
        return null;
      }
    } catch (e, stackTrace) {
      developer.log('Error exporting database to Excel',
          name: 'BackupService', error: e, stackTrace: stackTrace);
      _logService.log('Error exporting database to Excel',
          name: 'BackupService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Import database from Excel
  Future<bool> importDatabaseFromExcel() async {
    try {
      developer.log('Starting database import from Excel',
          name: 'BackupService');
      _logService.log('Starting database import from Excel',
          name: 'BackupService');

      // Ask user to choose file
      final result = await FilePicker.platform.pickFiles(
        dialogTitle: 'Select Database Backup File',
        type: FileType.custom,
        allowedExtensions: ['xlsx'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) {
        developer.log('User cancelled the file selection',
            name: 'BackupService');
        return false;
      }

      final filePath = result.files.first.path;
      if (filePath == null) {
        developer.log('File path is null', name: 'BackupService');
        return false;
      }

      // Read the Excel file
      final bytes = await File(filePath).readAsBytes();
      final excel = Excel.decodeBytes(bytes);

      // Get database instance
      final db = await _databaseService.database;

      // First, collect all EXTERNAL receipts that need special handling
      List<Map<String, dynamic>> externalReceipts = [];

      if (excel.tables.containsKey('common_receipt')) {
        final sheet = excel.tables['common_receipt']!;
        if (sheet.maxRows > 0) {
          // Get column names
          final List<String> columns = [];
          for (int i = 0; i < sheet.maxColumns; i++) {
            final cell = sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
            if (cell.value != null) {
              columns.add(cell.value.toString());
            } else {
              break;
            }
          }

          // Find EXTERNAL receipts
          for (int rowIndex = 1; rowIndex < sheet.maxRows; rowIndex++) {
            final Map<String, dynamic> rowData = {};
            bool hasData = false;

            for (int colIndex = 0; colIndex < columns.length; colIndex++) {
              final cell = sheet.cell(CellIndex.indexByColumnRow(
                  columnIndex: colIndex, rowIndex: rowIndex));
              final columnName = columns[colIndex];
              final cellValue = cell.value;

              if (cellValue != null) {
                hasData = true;
                if (cellValue is IntCellValue) {
                  rowData[columnName] = cellValue.value;
                } else if (cellValue is DoubleCellValue) {
                  rowData[columnName] = cellValue.value;
                } else {
                  String strValue = cellValue.toString();
                  if (strValue.isNotEmpty) {
                    rowData[columnName] = strValue;
                  }
                }
              }
            }

            if (hasData && rowData['family_id']?.toString() == 'EXTERNAL') {
              // Process EXTERNAL receipt data
              rowData['amount'] = _parseDoubleValue(rowData['amount'] ?? 0.0);
              rowData['book_no'] ??= '';
              rowData['leaf_no'] ??= '';
              rowData['payment_mode'] ??= 'Cash';

              // Ensure date is properly formatted
              if (rowData.containsKey('date') && rowData['date'] != null) {
                String dateStr = rowData['date'].toString();
                if (dateStr.contains('T')) {
                  dateStr = dateStr.split('T')[0];
                }
                rowData['date'] = dateStr;
              } else {
                rowData['date'] =
                    DateTime.now().toIso8601String().split('T')[0];
              }

              externalReceipts.add(rowData);
            }
          }
        }
      }

      developer.log(
          'Found ${externalReceipts.length} EXTERNAL receipts to process separately',
          name: 'BackupService');

      // Process each sheet/table
      await db.transaction((txn) async {
        // Clear existing data (in reverse order to handle foreign keys)
        final List<String> reversedTables = List.from(_tablesToBackup.reversed);

        for (final tableName in reversedTables) {
          if (excel.tables.containsKey(tableName)) {
            developer.log('Clearing existing data from $tableName',
                name: 'BackupService');
            await txn.delete(tableName);
          }
        }

        // Import data from sheets
        for (final tableName in _tablesToBackup) {
          if (!excel.tables.containsKey(tableName)) {
            developer.log('Sheet $tableName not found in Excel file, skipping',
                name: 'BackupService');
            continue;
          }

          developer.log('Starting import for table: $tableName',
              name: 'BackupService');

          final sheet = excel.tables[tableName]!;

          // Get header row (column names)
          if (sheet.maxRows == 0) {
            developer.log('Sheet $tableName is empty, skipping',
                name: 'BackupService');
            continue;
          }

          final List<String> columns = [];
          for (int i = 0; i < sheet.maxColumns; i++) {
            final cell = sheet
                .cell(CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
            if (cell.value != null) {
              columns.add(cell.value.toString());
            } else {
              break; // Stop at first null header cell
            }
          }

          if (columns.isEmpty) {
            developer.log('No columns found in sheet $tableName, skipping',
                name: 'BackupService');
            continue;
          }

          developer.log(
              'Importing data for table $tableName with columns: $columns',
              name: 'BackupService');

          // Process each data row
          for (int rowIndex = 1; rowIndex < sheet.maxRows; rowIndex++) {
            final Map<String, dynamic> rowData = {};
            bool hasData = false;

            for (int colIndex = 0; colIndex < columns.length; colIndex++) {
              final cell = sheet.cell(CellIndex.indexByColumnRow(
                  columnIndex: colIndex, rowIndex: rowIndex));
              final columnName = columns[colIndex];
              final cellValue = cell.value;

              try {
                if (cellValue != null) {
                  hasData = true;

                  // Skip the 'difference' field for daily_summary as it's generated
                  if (tableName == 'daily_summary' &&
                      columnName == 'difference') {
                    continue;
                  }

                  // Special handling for member_receipts, daily_summary, and monthly_summary tables
                  if (tableName == 'member_receipts' ||
                      tableName == 'daily_summary' ||
                      tableName == 'monthly_summary') {
                    if (columnName == 'date') {
                      // Ensure date is in correct format
                      String dateStr = cellValue.toString();
                      if (dateStr.contains('T')) {
                        dateStr = dateStr.split('T')[0];
                      }
                      rowData[columnName] = dateStr;
                    } else if (tableName == 'monthly_summary') {
                      if (columnName == 'year' || columnName == 'month') {
                        // Handle year and month fields
                        if (cellValue is IntCellValue) {
                          rowData[columnName] = cellValue.value;
                        } else {
                          String strValue = cellValue.toString().trim();
                          rowData[columnName] = int.tryParse(strValue) ?? 0;
                        }
                      } else if (columnName == 'event_income' ||
                          columnName == 'expense_by_description') {
                        // Handle JSON fields
                        try {
                          String jsonStr = cellValue.toString().trim();
                          if (jsonStr.isEmpty) {
                            rowData[columnName] = '{}';
                          } else {
                            // Ensure the string is valid JSON
                            if (!jsonStr.startsWith('{')) {
                              jsonStr = '{$jsonStr';
                            }
                            if (!jsonStr.endsWith('}')) {
                              jsonStr = '$jsonStr}';
                            }
                            rowData[columnName] = jsonStr;
                          }
                          developer.log(
                              'Processed $columnName JSON: ${rowData[columnName]}',
                              name: 'BackupService');
                        } catch (e) {
                          developer.log('Error processing $columnName JSON: $e',
                              name: 'BackupService');
                          rowData[columnName] = '{}';
                        }
                      } else if (columnName == 'total_income' ||
                          columnName == 'previous_balance' ||
                          columnName == 'total_balance' ||
                          columnName == 'total_expenses' ||
                          columnName == 'ending_balance') {
                        // Handle numeric fields
                        rowData[columnName] = _parseDoubleValue(cellValue);
                        developer.log(
                            'Processed $columnName value: ${rowData[columnName]}',
                            name: 'BackupService');
                      }
                    } else if (tableName == 'daily_summary' &&
                        (columnName == 'incoming' ||
                            columnName == 'expense' ||
                            columnName == 'net_balance')) {
                      // Special handling for daily_summary numeric fields
                      rowData[columnName] = _parseDoubleValue(cellValue);
                      developer.log(
                          'Processed $columnName value: ${rowData[columnName]}',
                          name: 'BackupService');
                    } else if (columnName == 'amount') {
                      // Handle numeric values for member_receipts
                      rowData[columnName] = _parseDoubleValue(cellValue);
                    } else if (columnName == 'id') {
                      // Handle ID field
                      rowData[columnName] = _parseIntValue(cellValue);
                    } else {
                      // For other fields, convert to string
                      rowData[columnName] = cellValue.toString();
                    }
                  } else if (tableName == 'office_bearers') {
                    // Special handling for office_bearers table
                    if (columnName == 'position' ||
                        columnName == 'name' ||
                        columnName == 'phone' ||
                        columnName == 'address') {
                      // Ensure these fields are strings
                      rowData[columnName] = cellValue.toString().trim();
                    } else if (columnName == 'last_updated') {
                      // Ensure last_updated is a valid date string
                      try {
                        DateTime.parse(
                            cellValue.toString()); // Validate date format
                        rowData[columnName] = cellValue.toString().trim();
                      } catch (e) {
                        rowData[columnName] = DateTime.now().toIso8601String();
                      }
                    }
                  } else if (tableName == 'family') {
                    // Special handling for family table
                    if (columnName == 'debt' ||
                        columnName == 'initial_debt' ||
                        columnName == 'reg_debt') {
                      // Handle numeric fields
                      rowData[columnName] = _parseDoubleValue(cellValue);
                      developer.log(
                          'Processed $columnName value: ${rowData[columnName]}',
                          name: 'BackupService');
                    } else if (columnName == 'blocked') {
                      // Handle boolean field
                      if (cellValue is IntCellValue) {
                        rowData[columnName] = cellValue.value;
                      } else {
                        String strValue = cellValue.toString().trim();
                        rowData[columnName] =
                            strValue == '1' || strValue.toLowerCase() == 'true'
                                ? 1
                                : 0;
                      }
                    } else if (columnName == 'dob') {
                      // Ensure date is properly formatted
                      if (cellValue != null &&
                          cellValue.toString().trim().isNotEmpty) {
                        String dateStr = cellValue.toString();
                        if (dateStr.contains('T')) {
                          dateStr = dateStr.split('T')[0];
                        }
                        rowData[columnName] = dateStr;
                      }
                    } else {
                      // For other fields, convert to string
                      rowData[columnName] = cellValue.toString();
                    }
                  } else if (tableName == 'log') {
                    // Special handling for log table
                    if (columnName == 'log_id') {
                      // Handle log_id as integer
                      rowData[columnName] = _parseIntValue(cellValue);
                    } else if (columnName == 'date') {
                      // Ensure date is a valid date string
                      try {
                        DateTime.parse(
                            cellValue.toString()); // Validate date format
                        rowData[columnName] = cellValue.toString().trim();
                      } catch (e) {
                        rowData[columnName] = DateTime.now().toIso8601String();
                      }
                    } else if (columnName == 'action' ||
                        columnName == 'details' ||
                        columnName == 'user_id') {
                      // Ensure these fields are strings (allow null for optional fields)
                      if (cellValue != null &&
                          cellValue.toString().trim().isNotEmpty) {
                        rowData[columnName] = cellValue.toString().trim();
                      } else if (columnName == 'action') {
                        // action is required, set default if empty
                        rowData[columnName] = 'Unknown Action';
                      } else {
                        // details and user_id can be null
                        rowData[columnName] = null;
                      }
                    }
                  } else {
                    // Original handling for other tables
                    if (cellValue is IntCellValue) {
                      rowData[columnName] = cellValue.value;
                    } else if (cellValue is DoubleCellValue) {
                      rowData[columnName] = cellValue.value;
                    } else {
                      String strValue = cellValue.toString();
                      if (strValue.isNotEmpty) {
                        rowData[columnName] = strValue;
                      }
                    }
                  }
                }
              } catch (e) {
                developer.log(
                    'Error processing cell data for $tableName.$columnName at row $rowIndex: $e',
                    name: 'BackupService');
              }
            }

            if (hasData && rowData.isNotEmpty) {
              try {
                // Special handling for member_receipts, daily_summary, monthly_summary, and log
                if (tableName == 'member_receipts' ||
                    tableName == 'daily_summary' ||
                    tableName == 'monthly_summary' ||
                    tableName == 'log') {
                  if (tableName == 'member_receipts') {
                    if (!rowData.containsKey('family_id') ||
                        !rowData.containsKey('event_id')) {
                      developer.log(
                          'Skipping member_receipts row due to missing required fields',
                          name: 'BackupService');
                      continue;
                    }
                  } else if (tableName == 'daily_summary') {
                    // Ensure all required numeric fields are present with default values
                    if (!rowData.containsKey('date')) {
                      developer.log(
                          'Skipping daily_summary row due to missing date',
                          name: 'BackupService');
                      continue;
                    }
                    // Set default values for numeric fields if they're missing
                    rowData['incoming'] ??= 0.0;
                    rowData['expense'] ??= 0.0;
                    // Remove 'difference' as it's a generated column
                    rowData.remove('difference');
                    // Ensure net_balance exists
                    if (!rowData.containsKey('net_balance') ||
                        rowData['net_balance'] == null) {
                      // Calculate net_balance if missing - this is critical for proper restoration
                      final incoming = rowData['incoming'] as double? ?? 0.0;
                      final expense = rowData['expense'] as double? ?? 0.0;
                      // Get previous day's balance if possible
                      try {
                        final dateStr = rowData['date'].toString();
                        final date = DateTime.parse(dateStr);
                        final prevDate = date.subtract(const Duration(days: 1));
                        final prevDateStr =
                            prevDate.toIso8601String().split('T')[0];

                        // Try to find previous day's summary
                        final prevSummary = await txn.query('daily_summary',
                            where: 'date = ?',
                            whereArgs: [prevDateStr],
                            limit: 1);

                        double prevBalance = 0.0;
                        if (prevSummary.isNotEmpty) {
                          prevBalance =
                              (prevSummary.first['net_balance'] as num?)
                                      ?.toDouble() ??
                                  0.0;
                        }

                        // Previous balance + today's difference
                        rowData['net_balance'] =
                            prevBalance + (incoming - expense);
                      } catch (e) {
                        // If anything goes wrong, just use incoming - expense as net_balance
                        rowData['net_balance'] = incoming - expense;
                        developer.log(
                            'Could not calculate proper net_balance, using simple difference: $e',
                            name: 'BackupService');
                      }
                    } else {
                      // Ensure net_balance is a double
                      rowData['net_balance'] =
                          _parseDoubleValue(rowData['net_balance']);
                    }

                    developer.log('Processing daily_summary row: $rowData',
                        name: 'BackupService');
                  } else if (tableName == 'monthly_summary') {
                    // Ensure all required fields are present with default values
                    if (!rowData.containsKey('year') ||
                        !rowData.containsKey('month')) {
                      developer.log(
                          'Skipping monthly_summary row due to missing year or month',
                          name: 'BackupService');
                      continue;
                    }
                    // Set default values for required fields if they're missing
                    rowData['event_income'] ??= '{}';
                    rowData['expense_by_description'] ??= '{}';
                    rowData['total_income'] ??= 0.0;
                    rowData['previous_balance'] ??= 0.0;
                    rowData['total_balance'] ??= 0.0;
                    rowData['total_expenses'] ??= 0.0;
                    rowData['ending_balance'] ??= 0.0;

                    developer.log('Processing monthly_summary row: $rowData',
                        name: 'BackupService');
                  } else if (tableName == 'bank_monthly' ||
                      tableName == 'bank_monthly_coop') {
                    // Ensure all required fields are present with default values
                    if (!rowData.containsKey('date')) {
                      developer.log(
                          'Skipping bank monthly row due to missing date',
                          name: 'BackupService');
                      continue;
                    }

                    // Convert numeric fields to proper type
                    for (String field in ['initial_amount', 'current_amount']) {
                      rowData[field] = _parseDoubleValue(rowData[field]);
                    }

                    // Ensure last_updated is a valid date string
                    if (!rowData.containsKey('last_updated') ||
                        rowData['last_updated'] == null) {
                      rowData['last_updated'] =
                          DateTime.now().toIso8601String();
                    }

                    developer.log('Processing bank monthly row: $rowData',
                        name: 'BackupService');
                  } else if (tableName == 'log') {
                    // Validation for log table
                    if (!rowData.containsKey('date') ||
                        !rowData.containsKey('action')) {
                      developer.log(
                          'Skipping log row due to missing required fields (date or action)',
                          name: 'BackupService');
                      continue;
                    }

                    // Ensure date is a valid date string
                    if (rowData['date'] == null ||
                        rowData['date'].toString().trim().isEmpty) {
                      rowData['date'] = DateTime.now().toIso8601String();
                    }

                    // Ensure action is not empty
                    if (rowData['action'] == null ||
                        rowData['action'].toString().trim().isEmpty) {
                      rowData['action'] = 'Unknown Action';
                    }

                    // Convert log_id to integer if present
                    if (rowData.containsKey('log_id') &&
                        rowData['log_id'] != null) {
                      rowData['log_id'] = _parseIntValue(rowData['log_id']);
                    }

                    developer.log('Processing log row: $rowData',
                        name: 'BackupService');
                  }
                } else if (tableName == 'common_receipt') {
                  // Special handling for common_receipt table
                  if (!rowData.containsKey('family_id') ||
                      rowData['family_id'] == null ||
                      rowData['family_id'].toString().trim().isEmpty) {
                    developer.log(
                        'Skipping common_receipt row due to missing or empty family_id',
                        name: 'BackupService');
                    continue;
                  }

                  final familyId = rowData['family_id'].toString().trim();

                  // Skip EXTERNAL receipts - they will be processed separately
                  if (familyId == 'EXTERNAL') {
                    developer.log(
                        'Skipping EXTERNAL receipt - will be processed separately',
                        name: 'BackupService');
                    continue;
                  }

                  // Ensure required fields have default values for regular receipts
                  rowData['amount'] =
                      _parseDoubleValue(rowData['amount'] ?? 0.0);
                  rowData['book_no'] ??= '';
                  rowData['leaf_no'] ??= '';
                  rowData['payment_mode'] ??= 'Cash';

                  // Ensure date is properly formatted
                  if (rowData.containsKey('date') && rowData['date'] != null) {
                    String dateStr = rowData['date'].toString();
                    if (dateStr.contains('T')) {
                      dateStr = dateStr.split('T')[0];
                    }
                    rowData['date'] = dateStr;
                  } else {
                    rowData['date'] =
                        DateTime.now().toIso8601String().split('T')[0];
                  }

                  developer.log(
                      'Processing common_receipt row (REGISTERED): $rowData',
                      name: 'BackupService');
                }

                await txn.insert(tableName, rowData,
                    conflictAlgorithm: ConflictAlgorithm.replace);
                developer.log('Successfully inserted row into $tableName',
                    name: 'BackupService');
              } catch (e) {
                // Enhanced error handling for foreign key constraint errors
                if (e.toString().contains('FOREIGN KEY constraint failed') &&
                    tableName == 'common_receipt') {
                  final familyId = rowData['family_id'].toString();
                  developer.log(
                      'Foreign key constraint failed for common_receipt - likely missing family_id: $familyId\nFull error: $e\nData: $rowData',
                      name: 'BackupService');

                  // Try to find if family exists
                  try {
                    final familyExists = await txn.query('family',
                        where: 'family_id = ?',
                        whereArgs: [familyId],
                        limit: 1);

                    if (familyExists.isEmpty) {
                      developer.log(
                          'Family with ID $familyId does not exist - skipping this common_receipt entry',
                          name: 'BackupService');
                    } else {
                      developer.log(
                          'Family exists but still got foreign key error - this might be a database transaction issue',
                          name: 'BackupService');
                    }
                  } catch (checkError) {
                    developer.log(
                        'Error checking family existence: $checkError',
                        name: 'BackupService');
                  }
                } else {
                  developer.log(
                      'Error inserting row data into $tableName: $e\nData: $rowData',
                      name: 'BackupService');
                }
              }
            }
          }

          developer.log('Imported data for table $tableName successfully',
              name: 'BackupService');
        }
      });

      // Now handle EXTERNAL receipts separately, outside of the transaction
      if (externalReceipts.isNotEmpty) {
        developer.log(
            'Processing ${externalReceipts.length} EXTERNAL receipts outside transaction',
            name: 'BackupService');

        // Disable foreign key constraints for EXTERNAL receipts
        await db.execute('PRAGMA foreign_keys = OFF');

        try {
          for (final receiptData in externalReceipts) {
            try {
              await db.insert('common_receipt', receiptData,
                  conflictAlgorithm: ConflictAlgorithm.replace);

              developer.log(
                  'Successfully inserted EXTERNAL receipt: ${receiptData['payer_name']} - ${receiptData['event_name']} - ₹${receiptData['amount']}',
                  name: 'BackupService');
            } catch (e) {
              developer.log(
                  'Failed to insert EXTERNAL receipt: $e\nData: $receiptData',
                  name: 'BackupService');
            }
          }
        } finally {
          // Re-enable foreign key constraints
          await db.execute('PRAGMA foreign_keys = ON');
        }

        developer.log('Completed processing EXTERNAL receipts',
            name: 'BackupService');
      }

      developer.log('Database import completed successfully',
          name: 'BackupService');
      _logService.log('Database import completed successfully',
          name: 'BackupService');

      // Log the restore operation to the database log table
      try {
        final db = await _databaseService.database;
        await db.insert('log', {
          'date': DateTime.now().toIso8601String(),
          'action': 'Database Restore Completed',
          'details':
              'Database successfully restored from Excel file: $filePath',
          'user_id': null,
        });
      } catch (e) {
        developer.log('Failed to log restore operation: $e',
            name: 'BackupService');
      }

      // Force database connection refresh to prevent "database closed" errors
      try {
        // Re-acquire database handle to ensure it's still valid
        await _databaseService.reinitializeDatabase();
        developer.log('Database connection refreshed after import',
            name: 'BackupService');
      } catch (e) {
        developer.log('Could not refresh database connection: $e',
            name: 'BackupService');
        // Continue anyway as the main operation was successful
      }

      return true;
    } catch (e, stackTrace) {
      developer.log('Error importing database from Excel',
          name: 'BackupService', error: e, stackTrace: stackTrace);
      _logService.log('Error importing database from Excel',
          name: 'BackupService', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // Helper methods for consistent parsing
  double _parseDoubleValue(dynamic value) {
    if (value is double) {
      return value;
    } else if (value is int) {
      return value.toDouble();
    } else if (value is IntCellValue) {
      return value.value.toDouble();
    } else if (value is DoubleCellValue) {
      return value.value;
    } else {
      String strValue = value.toString().replaceAll(',', '').trim();
      if (strValue.isEmpty) {
        return 0.0;
      }
      return double.tryParse(strValue) ?? 0.0;
    }
  }

  int _parseIntValue(dynamic value) {
    if (value is int) {
      return value;
    } else if (value is IntCellValue) {
      return value.value;
    } else {
      String strValue = value.toString().trim();
      return int.tryParse(strValue) ?? 0;
    }
  }
}
