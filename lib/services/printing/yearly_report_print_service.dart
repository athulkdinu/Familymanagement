import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

Future<String> generateYearlyReportHtml({
  required DateTime startDate,
  required DateTime endDate,
  required double startingBalance,
  required Map<String, double> eventIncome,
  required Map<String, double> expenseByDescription,
  required double totalIncome,
  required double totalExpenses,
  required double endingBalance,
}) async {
  final dateRangeStr =
      '${DateFormat('dd MMM yyyy').format(startDate)} - ${DateFormat('dd MMM yyyy').format(endDate)}';
  final html = '''
<!DOCTYPE html>
<html lang="ml">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Yearly Report - $dateRangeStr</title>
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
            margin-bottom: 5px;
            font-size: 18px;
            font-weight: bold;
        }
        .year {
            text-align: center;
            color: #1a237e;
            margin-bottom: 20px;
            font-size: 20px;
            font-weight: bold;
        }
        .statement-title {
            text-align: center;
            color: #1a237e;
            margin-bottom: 20px;
            font-size: 20px;
            font-weight: bold;
        }
        .report-container {
            display: flex;
            gap: 20px;
            margin-top: 20px;
        }
        .income-section, .expense-section {
            flex: 1;
        }
        .section-title {
            text-align: center;
            color: #1a237e;
            font-size: 18px;
            font-weight: bold;
            margin-bottom: 10px;
            padding: 10px;
            background-color: #e3eafc;
            border-radius: 4px;
        }
        table {
            width: 100%;
            border-collapse: collapse;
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
        .amount {
            text-align: right;
            font-weight: bold;
        }
        .income { color: #388e3c; }
        .expense { color: #d32f2f; }
        .balance { color: #1976d2; }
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
            .report-container {
                page-break-inside: avoid;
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
        <div class="title">എസ്. എൻ. ഡി. പി. യോഗം യൂണിയൻ, ചങ്ങനാശേരി</div>
        <div class="subtitle">എസ്. എൻ. ഡി. പി. യോഗം 1518-ാം നമ്പർ ശാഖാ യോഗത്തിൻ്റെ</div>
        <div class="year">${startDate.year}</div>
        <div class="statement-title">വർഷത്തെ വരവ് ചെലവ് സ്റ്റേറ്റ്മെൻ്റ്</div>
        
        <div class="report-container">
            <div class="income-section">
                <div class="section-title">വരുമാന വിശദാംശങ്ങൾ</div>
                <table>
                    <thead>
                        <tr>
                            <th>തിയതി</th>
                            <th>വിവരണം</th>
                            <th>തുക</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${eventIncome.entries.map((entry) => '''
                            <tr>
                                <td>${DateFormat('dd/MM/yyyy').format(startDate)}</td>
                                <td>${entry.key}</td>
                                <td class="amount income">₹${entry.value.toStringAsFixed(2)}</td>
                            </tr>
                        ''').join('')}
                        <tr class="summary-row">
                            <td colspan="2">മുൻ ബാലൻസ്</td>
                            <td class="amount balance">₹${startingBalance.toStringAsFixed(2)}</td>
                        </tr>
                        <tr class="summary-row">
                            <td colspan="2">ആകെ വരുമാനം</td>
                            <td class="amount income">₹${totalIncome.toStringAsFixed(2)}</td>
                        </tr>
                        <tr class="summary-row">
                            <td colspan="2">ആകെ വരുമാനം (മുൻ ബാലൻസ് ഉൾപ്പെടെ)</td>
                            <td class="amount balance">₹${(totalIncome + startingBalance).toStringAsFixed(2)}</td>
                        </tr>
                    </tbody>
                </table>
            </div>
            
            <div class="expense-section">
                <div class="section-title">ചെലവ് വിശദാംശങ്ങൾ</div>
                <table>
                    <thead>
                        <tr>
                            <th>തിയതി</th>
                            <th>വിവരണം</th>
                            <th>തുക</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${expenseByDescription.entries.map((entry) => '''
                            <tr>
                                <td>${DateFormat('dd/MM/yyyy').format(startDate)}</td>
                                <td>${entry.key}</td>
                                <td class="amount expense">₹${entry.value.toStringAsFixed(2)}</td>
                            </tr>
                        ''').join('')}
                        <tr class="summary-row">
                            <td colspan="2">ആകെ ചെലവ്</td>
                            <td class="amount expense">₹${totalExpenses.toStringAsFixed(2)}</td>
                        </tr>
                        <tr class="summary-row">
                            <td colspan="2">ബാലൻസ്</td>
                            <td class="amount balance">₹${endingBalance.toStringAsFixed(2)}</td>
                        </tr>
                        <tr class="summary-row">
                            <td colspan="2">വർഷാവസാന വ്യത്യാസം</td>
                            <td class="amount ${(endingBalance - startingBalance) >= 0 ? 'income' : 'expense'}">₹${(endingBalance - startingBalance).toStringAsFixed(2)}</td>
                        </tr>
                    </tbody>
                </table>
            </div>
        </div>
        <div class="footer">Generated by SNDP Br.No:1518 • ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}</div>
    </div>
</body>
</html>
''';

  // Save HTML to a temporary file
  final directory = await getTemporaryDirectory();
  final file = File(
      '${directory.path}/yearly_report_${startDate.year}_${endDate.year}.html');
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
