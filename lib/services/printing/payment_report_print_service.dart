import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

Future<String> generatePaymentReportHtml({
  required String eventName,
  required DateTime eventDate,
  required double costPerFamily,
  required List<Map<String, dynamic>> paidFamilies,
  required List<Map<String, dynamic>> unpaidFamilies,
  required double totalCollected,
  required double totalPending,
  required int totalFamilies,
  bool isCommonEvent = false,
  String? selectedStatus,
}) async {
  final eventDateStr = DateFormat('dd MMMM yyyy').format(eventDate);
  final html = '''
<!DOCTYPE html>
<html lang="ml">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title> - $eventName</title>
    <link href="https://fonts.googleapis.com/css2?family=Noto+Sans+Malayalam:wght@400;700&display=swap" rel="stylesheet">
    <style>
        @font-face {
            font-family: 'Rachana';
            src: url('file:///D:/flutterprojects/family_manager/family_manager/assets/fonts/RachanaMalayalam.ttf') format('truetype');
        }
        body {
            font-family: 'Noto Sans Malayalam', 'Rachana', Arial, sans-serif;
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
        .event-title {
            text-align: center;
            color: #1a237e;
            margin-bottom: 10px;
            font-size: 20px;
            font-weight: bold;
        }
        .event-date {
            text-align: center;
            color: #4527a0;
            margin-bottom: 20px;
            font-size: 16px;
        }
        .statement-title {
            text-align: center;
            color: #1a237e;
            margin-bottom: 20px;
            font-size: 20px;
            font-weight: bold;
        }
        .summary-section {
            background-color: #e3eafc;
            padding: 15px;
            border-radius: 8px;
            margin-bottom: 20px;
            border: 1px solid #1a237e;
        }
        .summary-row {
            display: flex;
            justify-content: space-between;
            margin-bottom: 8px;
            font-size: 16px;
        }
        .summary-label {
            color: #1a237e;
            font-weight: bold;
        }
        .summary-value {
            color: #4527a0;
            font-weight: bold;
        }
        .report-container {
            display: flex;
            gap: 15px;
            margin-top: 20px;
            flex-wrap: wrap;
        }
        .paid-section, .unpaid-section {
            flex: 1;
            min-width: 45%;
            max-width: 100%;
            overflow-x: auto;
        }
        .section-title {
            text-align: center;
            color: #1a237e;
            font-size: 18px;
            font-weight: bold;
            margin-bottom: 10px;
            padding: 10px;
            border-radius: 4px;
        }
        .paid-title {
            background-color: #e8f5e8;
            color: #2e7d32;
            border: 1px solid #4caf50;
        }
        .unpaid-title {
            background-color: #fff3e0;
            color: #ef6c00;
            border: 1px solid #ff9800;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            border: 1px solid #ddd;
            table-layout: fixed;
            word-wrap: break-word;
        }
        th, td {
            padding: 8px;
            text-align: left;
            border: 1px solid #ddd;
            overflow: hidden;
            text-overflow: ellipsis;
        }
        th:nth-child(1), td:nth-child(1) { width: 15%; } /* Family ID */
        th:nth-child(2), td:nth-child(2) { width: 35%; } /* Family Head */
        th:nth-child(3), td:nth-child(3) { width: 20%; } /* Status */
        th:nth-child(4), td:nth-child(4) { width: 15%; } /* Amount */
        th:nth-child(5), td:nth-child(5) { width: 15%; } /* Amount */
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
        .paid { color: #388e3c; }
        .partial { color: #1976d2; }
        .unpaid { color: #d32f2f; }
        .status-badge {
            padding: 4px 8px;
            border-radius: 4px;
            font-size: 12px;
            font-weight: bold;
            text-align: center;
        }
        .status-fully-paid {
            background-color: #e8f5e8;
            color: #2e7d32;
        }
        .status-partial {
            background-color: #e3f2fd;
            color: #1976d2;
        }
        .status-unpaid {
            background-color: #ffebee;
            color: #d32f2f;
        }
        .summary-row-table {
            background-color: #f5f5f5;
            font-weight: bold;
        }
        .summary-row-table td {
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
                padding: 15px;
            }
            .container {
                box-shadow: none;
                padding: 0;
            }
            .report-container {
                page-break-inside: avoid;
                flex-direction: column;
            }
            .paid-section, .unpaid-section {
                width: 100%;
                margin-bottom: 20px;
                page-break-inside: avoid;
            }
            table {
                page-break-inside: auto;
                font-size: 12px;
            }
            th, td {
                padding: 6px;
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
        @media screen and (max-width: 1200px) {
            .report-container {
                flex-direction: column;
            }
            .paid-section, .unpaid-section {
                width: 100%;
                margin-bottom: 20px;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <div class="title">എസ്. എൻ. ഡി. പി. യോഗം യൂണിയൻ, ചങ്ങനാശേരി</div>
        <div class="subtitle">എസ്. എൻ. ഡി. പി. യോഗം 1518-ാം നമ്പർ ശാഖാ യോഗം</div>
        <div class="event-title">$eventName</div>
        <div class="event-date">$eventDateStr</div>
        <div class="statement-title">${isCommonEvent ? 'കോമൺ റിസീറ്റ് റിപ്പോർട്ട്' : 'പേയ്മെൻ്റ് സ്റ്റാറ്റസ് റിപ്പോർട്ട്'}</div>
        
        <div class="summary-section">
            <div class="summary-row">
                <span class="summary-label">ഇവൻ്റ് നാം:</span>
                <span class="summary-value">$eventName</span>
            </div>
            <div class="summary-row">
                <span class="summary-label">ഇവൻ്റ് തീയതി:</span>
                <span class="summary-value">$eventDateStr</span>
            </div>
            ${!isCommonEvent ? '''
            <div class="summary-row">
                <span class="summary-label">ഓരോ കുടുംബത്തിനുള്ള നിരക്ക്:</span>
                <span class="summary-value">₹${costPerFamily.toStringAsFixed(2)}</span>
            </div>
            ''' : ''}
            <div class="summary-row">
                <span class="summary-label">${isCommonEvent ? 'ആകെ പേയ്മെൻ്റുകൾ:' : 'ആകെ കുടുംബങ്ങൾ:'}</span>
                <span class="summary-value">${isCommonEvent ? paidFamilies.length : totalFamilies}</span>
            </div>
            ${selectedStatus != null ? '''
            <div class="summary-row">
                <span class="summary-label">തിരഞ്ഞെടുത്ത സ്റ്റാറ്റസ്:</span>
                <span class="summary-value">$selectedStatus</span>
            </div>
            ''' : ''}
            ${!isCommonEvent ? '''
            <div class="summary-row">
                <span class="summary-label">പണം നൽകിയ കുടുംബങ്ങൾ:</span>
                <span class="summary-value">${paidFamilies.length}</span>
            </div>
            ''' : ''}
            ${!isCommonEvent ? '''
            <div class="summary-row">
                <span class="summary-label">പണം നൽകാത്ത കുടുംബങ്ങൾ:</span>
                <span class="summary-value">${unpaidFamilies.length}</span>
            </div>
            ''' : ''}
            <div class="summary-row">
                <span class="summary-label">ആകെ ശേഖരിച്ച തുക:</span>
                <span class="summary-value paid">₹${totalCollected.toStringAsFixed(2)}</span>
            </div>
            ${!isCommonEvent ? '''
            <div class="summary-row">
                <span class="summary-label">ബാക്കി തുക:</span>
                <span class="summary-value unpaid">₹${totalPending.toStringAsFixed(2)}</span>
            </div>
            ''' : ''}
        </div>
        
        <div class="report-container">
            ${paidFamilies.isNotEmpty ? '''
            <div class="paid-section">
                <div class="section-title paid-title">${isCommonEvent ? 'പണം നൽകിയവരുടെ വിശദാംശങ്ങൾ (${paidFamilies.length})' : 'പണം നൽകിയ/ഭാഗികമായി നൽകിയ കുടുംബങ്ങൾ (${paidFamilies.length})'}</div>
                <table>
                    <thead>
                        <tr>
                            <th>കുടുംബ ID</th>
                            <th>${isCommonEvent ? 'പേയർ നാം' : 'കുടുംബത്തലവൻ'}</th>
                            <th>സ്റ്റാറ്റസ്</th>
                            <th>${isCommonEvent ? 'തുക' : 'നൽകിയ തുക'}</th>
                            ${!isCommonEvent ? '<th>ബാക്കി തുക</th>' : ''}
                        </tr>
                    </thead>
                    <tbody>
                        ${paidFamilies.map((family) {
          if (isCommonEvent) {
            final amount = family['amount'] as double;
            final payerName = family['payer_name'] ?? family['head_name'];

            return '''
                              <tr>
                                  <td>${(family['family_id'] == null || family['family_id'] == 0) ? 'N/A' : family['family_id']}</td>
                                  <td>$payerName</td>
                                  <td><span class="status-badge status-fully-paid">പേയ്മെൻ്റ് ലഭിച്ചു</span></td>
                                  <td class="amount paid">₹${amount.toStringAsFixed(2)}</td>
                              </tr>
                            ''';
          } else {
            final remaining = family['remaining'] as double;
            final paidAmount = costPerFamily - remaining;
            final isFullyPaid = remaining == 0;
            final status = isFullyPaid ? 'പൂർണ്ണമായി നൽകി' : 'ഭാഗികമായി നൽകി';
            final statusClass =
                isFullyPaid ? 'status-fully-paid' : 'status-partial';

            return '''
                              <tr>
                                  <td>${family['family_id']}</td>
                                  <td>${family['head_name']}</td>
                                  <td><span class="status-badge $statusClass">$status</span></td>
                                  <td class="amount paid">₹${paidAmount.toStringAsFixed(2)}</td>
                                  <td class="amount ${isFullyPaid ? 'paid' : 'partial'}">₹${remaining.toStringAsFixed(2)}</td>
                              </tr>
                            ''';
          }
        }).join('')}
                        <tr class="summary-row-table">
                            <td colspan="${isCommonEvent ? '3' : '4'}">ആകെ ശേഖരിച്ച തുക</td>
                            <td class="amount paid">₹${isCommonEvent ? paidFamilies.fold<double>(0, (sum, family) => sum + (family['amount'] as double)).toStringAsFixed(2) : paidFamilies.fold<double>(0, (sum, family) => sum + (costPerFamily - (family['remaining'] as double))).toStringAsFixed(2)}</td>
                            ${!isCommonEvent ? '<td class="amount partial">₹${paidFamilies.fold<double>(0, (sum, family) => sum + (family['remaining'] as double)).toStringAsFixed(2)}</td>' : ''}
                        </tr>
                    </tbody>
                </table>
            </div>
            ''' : ''}
            
            ${!isCommonEvent && unpaidFamilies.isNotEmpty ? '''
            <div class="unpaid-section">
                <div class="section-title unpaid-title">പണം നൽകാത്ത കുടുംബങ്ങൾ (${unpaidFamilies.length})</div>
                <table>
                    <thead>
                        <tr>
                            <th>കുടുംബ ID</th>
                            <th>ഗൃഹനാഥൻ</th>
                            <th>സ്റ്റാറ്റസ്</th>
                            <th>നിരക്ക്</th>
                            <th>ബാക്കി തുക</th>
                        </tr>
                    </thead>
                    <tbody>
                        ${unpaidFamilies.map((family) {
          final remaining = family['remaining'] as double;

          return '''
                            <tr>
                                <td>${family['family_id']}</td>
                                <td>${family['head_name']}</td>
                                <td><span class="status-badge status-unpaid">പണം നൽകിയിട്ടില്ല</span></td>
                                <td class="amount">₹${costPerFamily.toStringAsFixed(2)}</td>
                                <td class="amount unpaid">₹${remaining.toStringAsFixed(2)}</td>
                            </tr>
                          ''';
        }).join('')}
                        <tr class="summary-row-table">
                            <td colspan="3">ആകെ ബാക്കി തുക</td>
                            <td class="amount">₹${(unpaidFamilies.length * costPerFamily).toStringAsFixed(2)}</td>
                            <td class="amount unpaid">₹${unpaidFamilies.fold<double>(0, (sum, family) => sum + (family['remaining'] as double)).toStringAsFixed(2)}</td>
                        </tr>
                    </tbody>
                </table>
            </div>
            ''' : ''}
        </div>
        <div class="footer">Generated by SNDP Br.No:1518 • ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}</div>
    </div>
</body>
</html>
''';

  // Save HTML to a temporary file
  final directory = await getTemporaryDirectory();
  final fileName =
      'payment_report_${eventName.replaceAll(' ', '_')}_${DateTime.now().millisecondsSinceEpoch}.html';
  final file = File('${directory.path}/$fileName');
  await file.writeAsString(html);
  return file.path;
}

Future<void> openPaymentReportInBrowser(String filePath) async {
  final uri = Uri.file(filePath);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  } else {
    throw 'Could not open $uri';
  }
}
