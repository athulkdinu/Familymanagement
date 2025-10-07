import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

enum TransactionPrintType { all, paid, unpaid }

Future<String> generateMemberTransactionHtml({
  required String familyId,
  required String headName,
  required String address,
  required String? contact,
  required String? unit,
  required List<Map<String, dynamic>> allTransactions,
  required TransactionPrintType printType,
}) async {
  final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 2);
  final dateFormat = DateFormat('dd/MM/yyyy');

  // Filter transactions based on print type
  List<Map<String, dynamic>> filteredTransactions;
  String reportTitle;
  String statusBadgeClass;

  switch (printType) {
    case TransactionPrintType.paid:
      filteredTransactions = allTransactions.where((transaction) {
        final balance = transaction['balance'] ?? 0.0;
        return balance <= 0; // Paid transactions have zero or negative balance
      }).toList();
      reportTitle = 'Paid Transactions Report';
      statusBadgeClass = 'paid-status';
      break;
    case TransactionPrintType.unpaid:
      filteredTransactions = allTransactions.where((transaction) {
        final balance = transaction['balance'] ?? 0.0;
        return balance > 0; // Unpaid transactions have positive balance
      }).toList();
      reportTitle = 'Unpaid Transactions Report';
      statusBadgeClass = 'unpaid-status';
      break;
    case TransactionPrintType.all:
    default:
      filteredTransactions = allTransactions;
      reportTitle = 'Complete Transactions Report';
      statusBadgeClass = 'all-status';
      break;
  }

  // Calculate totals for filtered transactions
  double totalAmount = 0;
  double totalCredit = 0;
  double totalBalance = 0;
  int paidCount = 0;
  int unpaidCount = 0;

  for (final transaction in filteredTransactions) {
    totalAmount += (transaction['total_amount'] ?? 0.0);
    totalCredit += (transaction['credit_amount'] ?? 0.0);
    totalBalance += (transaction['balance'] ?? 0.0);

    final balance = transaction['balance'] ?? 0.0;
    if (balance <= 0) {
      paidCount++;
    } else {
      unpaidCount++;
    }
  }

  final html = '''
<!DOCTYPE html>
<html lang="ml">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>$reportTitle - $familyId</title>
    <style>
        @font-face {
            font-family: 'Rachana';
            src: url('file:///D:/flutterprojects/family_manager/family_manager/assets/fonts/RachanaMalayalam.ttf') format('truetype');
        }
        
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: 'Rachana', 'Times New Roman', Georgia, serif;
            line-height: 1.4;
            color: #000000;
            background-color: #ffffff;
            font-size: 12px;
        }
        
        .document-container {
            max-width: 210mm;
            margin: 0 auto;
            background: #ffffff;
            padding: 20mm;
            min-height: 297mm;
            border: 1px solid #000000;
            box-shadow: 0 0 3mm rgba(0, 0, 0, 0.1);
        }
        
        /* Document Header */
        .document-header {
            border: 2px solid #000000;
            margin-bottom: 25px;
            background: #ffffff;
        }
        
        .organization-section {
            text-align: center;
            padding: 15px;
            border-bottom: 1px solid #000000;
            background: linear-gradient(to bottom, #f8f9fa, #ffffff);
        }
        
        .organization-name {
            font-size: 22px;
            font-weight: 900;
            color: #000000;
            margin-bottom: 5px;
            letter-spacing: 2px;
            text-transform: uppercase;
        }
        
        .organization-subtitle {
            font-size: 14px;
            color: #333333;
            margin-bottom: 3px;
            font-weight: 600;
        }
        
        .branch-registration {
            font-size: 11px;
            color: #666666;
            font-style: italic;
        }
        
        .document-title-section {
            text-align: center;
            padding: 12px;
            background: #f8f9fa;
        }
        
        .document-title {
            font-size: 18px;
            font-weight: 800;
            color: #000000;
            margin-bottom: 8px;
            text-transform: uppercase;
            letter-spacing: 1.5px;
        }
        
        .document-subtitle {
            font-size: 12px;
            font-weight: 600;
            color: #333333;
            text-transform: uppercase;
            letter-spacing: 1px;
            border: 1px solid #000000;
            padding: 4px 12px;
            display: inline-block;
            background: #ffffff;
        }
        
        /* Document Control Information */
        .document-control {
            display: flex;
            justify-content: space-between;
            align-items: center;
            margin: 20px 0;
            padding: 12px;
            background: #f8f9fa;
            border: 1px solid #cccccc;
            font-size: 11px;
        }
        
        .control-left, .control-right {
            display: flex;
            flex-direction: column;
            gap: 4px;
        }
        
        .control-label {
            font-weight: 600;
            color: #000000;
        }
        
        .control-value {
            font-family: 'Courier New', monospace;
            color: #333333;
        }
        
        /* Section Headers */
        .section-container {
            margin: 20px 0;
            border: 1px solid #000000;
            background: #ffffff;
        }
        
        .section-header {
            background: linear-gradient(to right, #000000, #333333);
            color: #ffffff;
            padding: 10px 15px;
            font-size: 14px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 1px;
            border-bottom: 1px solid #000000;
        }
        
        .section-content {
            padding: 18px;
            background: #ffffff;
        }
        
        /* Family Details Grid */
        .details-grid {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 12px 25px;
            border: 1px solid #cccccc;
            padding: 15px;
            background: #fafafa;
        }
        
        .detail-row {
            display: flex;
            align-items: center;
            padding: 8px 0;
            border-bottom: 1px dotted #cccccc;
            font-size: 12px;
        }
        
        .detail-label {
            font-weight: 700;
            color: #000000;
            min-width: 110px;
            text-transform: uppercase;
            font-size: 10px;
            letter-spacing: 0.5px;
        }
        
        .detail-value {
            color: #333333;
            font-weight: 500;
            flex: 1;
            font-family: 'Courier New', monospace;
        }
        
        /* Financial Summary */
        .summary-grid {
            display: grid;
            grid-template-columns: repeat(4, 1fr);
            gap: 15px;
            margin-bottom: 18px;
        }
        
        .summary-item {
            text-align: center;
            padding: 12px;
            border: 1px solid #000000;
            background: #f8f9fa;
        }
        
        .summary-label {
            font-size: 10px;
            color: #666666;
            font-weight: 600;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            margin-bottom: 6px;
            border-bottom: 1px solid #cccccc;
            padding-bottom: 4px;
        }
        
        .summary-value {
            font-size: 15px;
            font-weight: 800;
            color: #000000;
            font-family: 'Courier New', monospace;
        }
        
        .summary-breakdown {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 15px;
            margin-top: 12px;
        }
        
        /* Professional Table */
        .table-container {
            border: 2px solid #000000;
            margin: 18px 0;
            background: #ffffff;
        }
        
        .table-header {
            background: #000000;
            color: #ffffff;
            padding: 8px 12px;
            font-size: 12px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 1px;
        }
        
        table {
            width: 100%;
            border-collapse: collapse;
            background: #ffffff;
            font-size: 11px;
        }
        
        th {
            background: linear-gradient(to bottom, #333333, #000000);
            color: #ffffff;
            padding: 10px 6px;
            text-align: center;
            font-weight: 700;
            font-size: 10px;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            border: 1px solid #000000;
            vertical-align: middle;
        }
        
        td {
            padding: 8px 6px;
            border: 1px solid #cccccc;
            vertical-align: middle;
            font-size: 11px;
        }
        
        tr:nth-child(even) {
            background: #f8f9fa;
        }
        
        tr:nth-child(odd) {
            background: #ffffff;
        }
        
        .amount {
            text-align: right;
            font-weight: 600;
            font-family: 'Courier New', monospace;
        }
        
        .credit {
            color: #006400;
        }
        
        .balance {
            font-weight: 700;
        }
        
        .balance.positive {
            color: #cc0000;
            font-weight: 800;
        }
        
        .balance.negative {
            color: #006400;
            font-weight: 800;
        }
        
        .balance.zero {
            color: #666666;
        }
        
        .status-badge {
            padding: 3px 8px;
            border: 1px solid #000000;
            font-size: 9px;
            font-weight: 700;
            text-transform: uppercase;
            letter-spacing: 0.5px;
            text-align: center;
        }
        
        .status-paid {
            background: #e8f5e8;
            color: #006400;
        }
        
        .status-unpaid {
            background: #ffeaea;
            color: #cc0000;
        }
        
        .totals-row {
            background: linear-gradient(to bottom, #e9ecef, #f8f9fa) !important;
            border-top: 2px solid #000000 !important;
            border-bottom: 2px solid #000000 !important;
        }
        
        .totals-row td {
            padding: 10px 6px;
            font-size: 12px;
            font-weight: 800;
            color: #000000;
            border-left: 1px solid #000000;
            border-right: 1px solid #000000;
        }
        
        /* Footer Section */
        .document-footer {
            margin-top: 30px;
            padding-top: 18px;
            border-top: 2px solid #000000;
            font-size: 9px;
            color: #666666;
        }
        
        .footer-grid {
            display: grid;
            grid-template-columns: 1fr auto 1fr;
            align-items: center;
            gap: 25px;
        }
        
        .footer-left {
            text-align: left;
        }
        
        .footer-center {
            text-align: center;
            font-weight: 700;
            color: #000000;
        }
        
        .footer-right {
            text-align: right;
        }
        
        .generation-note {
            text-align: center;
            margin-top: 12px;
            font-size: 8px;
            color: #999999;
            font-style: italic;
        }
        
        /* No Transactions Styling */
        .no-transactions {
            text-align: center;
            padding: 35px;
            border: 2px dashed #cccccc;
            background: #f8f9fa;
            color: #666666;
            font-size: 13px;
            font-style: italic;
        }
        
        /* Print Optimizations */
        @media print {
            body {
                margin: 0;
                padding: 0;
                background: #ffffff;
            }
            
            .document-container {
                box-shadow: none;
                border: none;
                margin: 0;
                padding: 15mm;
                max-width: none;
                min-height: auto;
            }
            
            table {
                page-break-inside: auto;
            }
            
            tr {
                page-break-inside: avoid;
                page-break-after: auto;
            }
            
            thead {
                display: table-header-group;
            }
            
            .section-container {
                page-break-inside: avoid;
            }
        }
        
        @page {
            size: A4;
            margin: 15mm;
        }
    </style>
</head>
<body>
    <div class="document-container">
        <!-- Document Header -->
        <div class="document-header">
            <div class="organization-section">
                <div class="organization-name">എസ്‌.എൻ‌.ഡി.പി. യോഗം</div>
                <div class="organization-subtitle">SNDP YOGAM BRANCH NO: 1518</div>
                <div class="branch-registration">Registered under Societies Registration Act | Est. 1903</div>
            </div>
            <div class="document-title-section">
                <div class="document-title">$reportTitle</div>
                <div class="document-subtitle">
                    ${printType == TransactionPrintType.paid ? 'PAID TRANSACTIONS REPORT' : printType == TransactionPrintType.unpaid ? 'UNPAID TRANSACTIONS REPORT' : 'COMPREHENSIVE TRANSACTION REPORT'}
                </div>
            </div>
        </div>

        <!-- Document Control Information -->
        <div class="document-control">
            <div class="control-left">
                <div><span class="control-label">Family ID:</span> <span class="control-value">$familyId</span></div>
                <div><span class="control-label">Report Type:</span> <span class="control-value">${printType == TransactionPrintType.paid ? 'PAID ONLY' : printType == TransactionPrintType.unpaid ? 'UNPAID ONLY' : 'ALL TRANSACTIONS'}</span></div>
            </div>
            <div class="control-right">
                <div><span class="control-label">Generated:</span> <span class="control-value">${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}</span></div>
                <div><span class="control-label">Records:</span> <span class="control-value">${filteredTransactions.length} transactions</span></div>
            </div>
        </div>

        <!-- Family Information Section -->
        <div class="section-container">
            <div class="section-header">Family Information</div>
            <div class="section-content">
                <div class="details-grid">
                    <div class="detail-row">
                        <span class="detail-label">Family Head:</span>
                        <span class="detail-value">$headName</span>
                    </div>
                    <div class="detail-row">
                        <span class="detail-label">Family ID:</span>
                        <span class="detail-value">$familyId</span>
                    </div>
                    <div class="detail-row">
                        <span class="detail-label">Address:</span>
                        <span class="detail-value">${address.isNotEmpty ? address : 'NOT PROVIDED'}</span>
                    </div>
                    <div class="detail-row">
                        <span class="detail-label">Contact:</span>
                        <span class="detail-value">${contact ?? 'NOT PROVIDED'}</span>
                    </div>
                    ${unit != null ? '''
                    <div class="detail-row">
                        <span class="detail-label">Unit:</span>
                        <span class="detail-value">$unit</span>
                    </div>
                    ''' : ''}
                    <div class="detail-row">
                        <span class="detail-label">Report Date:</span>
                        <span class="detail-value">${DateFormat('dd MMMM yyyy').format(DateTime.now())}</span>
                    </div>
                </div>
            </div>
        </div>

        <!-- Financial Summary Section -->
        <div class="section-container">
            <div class="section-header">Financial Summary</div>
            <div class="section-content">
                <div class="summary-grid">
                    <div class="summary-item">
                        <div class="summary-label">Total Records</div>
                        <div class="summary-value">${filteredTransactions.length}</div>
                    </div>
                    <div class="summary-item">
                        <div class="summary-label">Total Amount</div>
                        <div class="summary-value">${currencyFormat.format(totalAmount)}</div>
                    </div>
                    <div class="summary-item">
                        <div class="summary-label">Amount Paid</div>
                        <div class="summary-value">${currencyFormat.format(totalCredit)}</div>
                    </div>
                    <div class="summary-item">
                        <div class="summary-label">Outstanding</div>
                        <div class="summary-value">${currencyFormat.format(totalBalance)}</div>
                    </div>
                </div>
                ${printType == TransactionPrintType.all ? '''
                <div class="summary-breakdown">
                    <div class="summary-item">
                        <div class="summary-label">Paid Transactions</div>
                        <div class="summary-value">$paidCount</div>
                    </div>
                    <div class="summary-item">
                        <div class="summary-label">Unpaid Transactions</div>
                        <div class="summary-value">$unpaidCount</div>
                    </div>
                </div>
                ''' : ''}
            </div>
        </div>

        <!-- Transaction Details Section -->
        <div class="section-container">
            <div class="section-header">Transaction Details</div>
            <div class="section-content">
                ${filteredTransactions.isEmpty ? '''
                <div class="no-transactions">
                    <strong>NO TRANSACTIONS FOUND</strong><br>
                    <em>No transactions match the selected criteria.</em>
                </div>
                ''' : '''
                <div class="table-container">
                    <div class="table-header">Transaction Records</div>
                    <table>
                        <thead>
                            <tr>
                                <th style="width: 6%;">S.No</th>
                                <th style="width: 11%;">Date</th>
                                <th style="width: 12%;">Receipt No</th>
                                <th style="width: 28%;">Event/Program</th>
                                <th style="width: 11%;">Total Amt</th>
                                <th style="width: 11%;">Paid Amt</th>
                                <th style="width: 11%;">Balance</th>
                                <th style="width: 10%;">Status</th>
                            </tr>
                        </thead>
                        <tbody>
                            ${filteredTransactions.asMap().entries.map((entry) {
              final index = entry.key;
              final transaction = entry.value;
              final balance = transaction['balance'] ?? 0.0;
              final balanceClass = balance > 0
                  ? 'positive'
                  : (balance < 0 ? 'negative' : 'zero');
              final status = balance <= 0 ? 'PAID' : 'UNPAID';
              final statusClass =
                  balance <= 0 ? 'status-paid' : 'status-unpaid';

              return '''
                            <tr>
                                <td style="text-align: center; font-weight: 600;">${(index + 1).toString().padLeft(2, '0')}</td>
                                <td style="text-align: center;">${transaction['date'] != null ? dateFormat.format(DateTime.parse(transaction['date'])) : 'N/A'}</td>
                                <td style="text-align: center; font-family: Courier;">${(transaction['book_no']?.toString() ?? '')}${transaction['leaf_no'] != null ? '/${transaction['leaf_no'].toString().padLeft(3, '0')}' : ''}</td>
                                <td style="font-weight: 500;">${transaction['event_name'] ?? 'UNSPECIFIED'}</td>
                                <td class="amount">${currencyFormat.format(transaction['total_amount'] ?? 0)}</td>
                                <td class="amount credit">${currencyFormat.format(transaction['credit_amount'] ?? 0)}</td>
                                <td class="amount balance $balanceClass">${currencyFormat.format(balance)}</td>
                                <td style="text-align: center;"><span class="status-badge $statusClass">$status</span></td>
                            </tr>
                            ''';
            }).join('')}
                            <tr class="totals-row">
                                <td colspan="4" style="text-align: right; font-weight: 800;">TOTAL:</td>
                                <td class="amount" style="font-weight: 800;">${currencyFormat.format(totalAmount)}</td>
                                <td class="amount" style="font-weight: 800;">${currencyFormat.format(totalCredit)}</td>
                                <td class="amount" style="font-weight: 800;">${currencyFormat.format(totalBalance)}</td>
                                <td style="text-align: center; font-weight: 800;">${filteredTransactions.length}</td>
                            </tr>
                        </tbody>
                    </table>
                </div>
                '''}
            </div>
        </div>

        <!-- Document Footer -->
        <div class="document-footer">
            <div class="footer-grid">
                <div class="footer-left">
                    <div>SNDP Yogam Branch 1518</div>
                    <div>Established 1903</div>
                </div>
                <div class="footer-center">
                    <div>Page 1 of 1</div>
                </div>
                <div class="footer-right">
                    <div>Generated: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}</div>
                    <div>Family Management System</div>
                </div>
            </div>
            <div class="generation-note">
                This is a computer-generated document for administrative purposes.
            </div>
        </div>
    </div>
</body>
</html>
''';

  // Save HTML to a temporary file
  final directory = await getTemporaryDirectory();
  final typePrefix = printType == TransactionPrintType.paid
      ? 'paid'
      : printType == TransactionPrintType.unpaid
          ? 'unpaid'
          : 'all';
  final fileName =
      'member_transactions_${typePrefix}_${familyId}_${DateTime.now().millisecondsSinceEpoch}.html';
  final file = File('${directory.path}/$fileName');
  await file.writeAsString(html);

  return file.path;
}

Future<void> openHtmlInBrowser(String filePath) async {
  final uri = Uri.file(filePath);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  } else {
    throw 'Could not open $uri';
  }
}
