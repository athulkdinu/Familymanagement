import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

Future<String> generateDailyReportHtml({
  required DateTime date,
  DateTime? endDate,
  required Map<String, dynamic>? dailySummary,
  required List<Map<String, dynamic>> transactions,
}) async {
  final dateStr = endDate == null
      ? DateFormat('dd MMMM yyyy').format(date)
      : "${DateFormat('dd MMMM yyyy').format(date)} - ${DateFormat('dd MMMM yyyy').format(endDate)}";
  final totalIncome = dailySummary?['incoming'] ?? 0.0;
  final totalExpense = dailySummary?['expense'] ?? 0.0;
  final netBalance = dailySummary?['net_balance'] ?? 0.0;
  final lastDayDate = dailySummary?['last_day_date'] as DateTime?;
  final difference = dailySummary?['difference'] ?? totalIncome - totalExpense;

  final netBalanceStr = lastDayDate != null
      ? "Net Balance (${DateFormat('dd MMMM yyyy').format(lastDayDate)})"
      : "Net Balance";

  final html = '''
<!DOCTYPE html>
<html lang="ml">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
     <!--title>Daily Report - $dateStr</title-->
    <style>
        @font-face {
            font-family: 'Rachana';
            src: url('file:///D:/flutterprojects/family_manager/family_manager/assets/fonts/RachanaMalayalam.ttf') format('truetype');
        }
        body {
            font-family: 'Rachana', Arial, sans-serif;
            margin: 20px;
            background-color: #f5f5f5;
        }
        .container {
            max-width: 1200px;
            margin: 0 auto;
            background-color: white;
            padding: 20px;
            box-shadow: 0 0 10px rgba(0,0,0,0.1);
        }
        .title {
            text-align: center;
            color: #1a237e;
            margin-bottom: 5px;
            font-size: 24px;
            font-weight: bold;
        }
        .subtitle {
            text-align: center;
            color: #4527a0;
            margin-bottom: 20px;
            font-size: 18px;
            font-weight: bold;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 20px;
            border: 1px solid #ddd;
        }
        th, td {
            padding: 12px;
            text-align: left;
            border: 1px solid #ddd;
        }
        th {
            background-color: #e3eafc;
            color: #1a237e;
            font-weight: bold;
        }
        tr:nth-child(even) {
            background-color: #f8f9fa;
        }
        tr:hover {
            background-color: #f5f5f5;
        }
        .amount-pos { 
            color: #388e3c; 
            font-weight: bold;
            text-align: right;
        }
        .amount-neg { 
            color: #d32f2f; 
            font-weight: bold;
            text-align: right;
        }
        .summary-row {
            background-color: #f5f5f5;
            font-weight: bold;
        }
        .summary-row td {
            border-top: 2px solid #1a237e;
        }
        .footer {
            text-align: right;
            color: #888;
            font-size: 0.95em;
            margin-top: 2em;
        }
        @media print {
            body {
                background-color: white;
                margin: 0;
                padding: 20px;
            }
            .container {
                box-shadow: none;
                padding: 0;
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
            .footer {
                position: fixed;
                bottom: 0;
                right: 20px;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="title">S.N.D.P Br.No:1518 - തോട്ടയ്ക്കാട്</div>
        <div class="subtitle">നാൾവഴി - $dateStr</div>
        
        <table>
            <thead>
                <tr>
                    <th>തിയതി</th>
                    <th>ഫാമിലി ഐഡി</th>
                    <th>പേര്</th>
                    <th>ബുക്ക് നമ്പർ</th>
                    <th>ലീഫ് നമ്പർ</th>
                    <th>ഇനം</th>
                    <th>തുക</th>
                    <th>വൗച്ചർ നമ്പർ</th>
                    <th>പേര്</th>
                    <th>ഇനം</th>
                    <th>തുക</th>
                </tr>
            </thead>
            <tbody>
                ${transactions.map((row) => '''
                    <tr>
                        <td>${row['date'] is DateTime ? DateFormat('dd/MM/yyyy').format(row['date']) : row['date'] ?? '-'}</td>
                        <td>${row['family_id'] ?? '-'}</td>
                        <td>${row['payer_name'] ?? '-'}</td>
                        <td>${row['book_no'] ?? '-'}</td>
                        <td>${row['leaf_no'] ?? '-'}</td>
                        <td>${row['event'] ?? '-'}</td>
                        <td class="${(row['amount'] ?? 0) > 0 ? 'amount-pos' : (row['amount'] ?? 0) < 0 ? 'amount-neg' : ''}">₹${(row['amount'] ?? 0).toStringAsFixed(2)}</td>
                        <td>${row['voucher_no'] ?? '-'}</td>
                        <td>${row['name'] ?? '-'}</td>
                        <td>${row['voucher_event'] ?? '-'}</td>
                        <td class="amount-neg">${row['voucher_amount'] != null && row['voucher_amount'] != 0 ? '₹${row['voucher_amount'].toStringAsFixed(2)}' : '-'}</td>
                    </tr>
                ''').join('')}
                <tr class="summary-row">
                    <td colspan="6">ആകെ വരുമാനം</td>
                    <td class="amount-pos">₹${totalIncome.toStringAsFixed(2)}</td>
                    <td colspan="3">ആകെ ചെലവ്</td>
                    <td class="amount-neg">₹${totalExpense.toStringAsFixed(2)}</td>
                </tr>
                <tr class="summary-row">
                    <td colspan="10">ആകെ വ്യത്യാസം</td>
                    <td class="${difference >= 0 ? 'amount-pos' : 'amount-neg'}">₹${difference.toStringAsFixed(2)}</td>
                </tr>
                <tr class="summary-row">
                    <td colspan="10">$netBalanceStr</td>
                    <td class="${netBalance >= 0 ? 'amount-pos' : 'amount-neg'}">₹${netBalance.toStringAsFixed(2)}</td>
                </tr>
            </tbody>
        </table>
        <!--div class="footer">Generated by SNDP Br.No:1518 • ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}</div-->
    </div>
</body>
</html>
''';

  // Save HTML to a temporary file
  final directory = await getTemporaryDirectory();
  final filePrefix = endDate == null ? 'daily_report' : 'range_report';
  final dateFormat = DateFormat('yyyyMMdd');
  final fileName = endDate == null
      ? '${filePrefix}_${dateFormat.format(date)}.html'
      : '${filePrefix}_${dateFormat.format(date)}_to_${dateFormat.format(endDate)}.html';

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
