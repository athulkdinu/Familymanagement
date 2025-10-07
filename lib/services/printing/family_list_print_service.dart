import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

Future<String> generateFamilyListHtml({
  required List<List<String>> rows,
}) async {
  final html = '''
<!DOCTYPE html>
<html lang="ml">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Family List</title>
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
        h1 {
            text-align: center;
            color: #333;
            margin-bottom: 30px;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 20px;
        }
        th, td {
            padding: 12px;
            text-align: left;
            border: 1px solid #ddd;
        }
        th {
            background-color: #f8f9fa;
            font-weight: bold;
        }
        tr:nth-child(even) {
            background-color: #f8f9fa;
        }
        tr:hover {
            background-color: #f5f5f5;
        }
        .balance {
            text-align: right;
        }
        @media print {
            body {
                background-color: white;
            }
            .container {
                box-shadow: none;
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
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>എസ്‌.എൻ‌.ഡി.പി. യോഗം 1518-ാം നമ്പർ ശാഖ</h1>
        <table>
            <thead>
                <tr>
                    <th>കുടുംബ ഐഡി</th>
                    <th>ഗൃഹനാഥൻ</th>
                    <th>വിലാസം</th>
                    <th>ഫോൺ നമ്പർ</th>
                    <th class="balance">ബാലൻസ്</th>
                </tr>
            </thead>
            <tbody>
                ${rows.map((row) => '''
                <tr>
                    <td>${row[0]}</td>
                    <td>${row[1]}</td>
                    <td>${row[2]}</td>
                    <td>${row[3]}</td>
                    <td class="balance">${row[4]}</td>
                </tr>
                ''').join('')}
            </tbody>
        </table>
    </div>
</body>
</html>
''';

  // Save HTML to a temporary file
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/family_list.html');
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

Future<String> generateEventListHtml({
  required List<Map<String, dynamic>> paidEvents,
  required List<Map<String, dynamic>> unpaidEvents,
  required List<Map<String, dynamic>> partialEvents,
  required String familyHeadName,
  required bool includePaid,
  required bool includeUnpaid,
  required bool includePartial,
  required double familyDebt,
  String? familyId,
  String? unit,
}) async {
  final dateFormat = DateFormat('dd/MM/yyyy');
  final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 0);

  final html = '''
    <!DOCTYPE html>
    <html>
    <head>
      <meta charset="UTF-8">
      <title>Family Event List</title>
      <style>
        body {
          font-family: Arial, sans-serif;
          margin: 20px;
          color: #333;
        }
        .header {
          background-color: #232c7c;
          color: #fff;
          border-radius: 12px 12px 0 0;
          padding: 32px 32px 16px 32px;
          text-align: center;
        }
        .header-title {
          font-size: 2.2rem;
          font-weight: bold;
          margin-bottom: 18px;
        }
        .header-details {
          display: flex;
          flex-wrap: wrap;
          justify-content: center;
          gap: 40px;
          margin-bottom: 0;
        }
        .header-details .detail {
          font-size: 1.1rem;
          font-weight: 500;
          margin-bottom: 0;
        }
        .header-details .label {
          font-weight: 600;
          margin-right: 6px;
        }
        .summary {
          margin: 0 auto 32px auto;
          padding: 20px 32px;
          background-color: #f8f9fa;
          border-radius: 0 0 12px 12px;
          max-width: 900px;
        }
        .summary h2 {
          color: #1a237e;
          margin-top: 0;
        }
        .summary-row {
          display: flex;
          justify-content: flex-start;
          gap: 32px;
          font-size: 1.1rem;
        }
        .section {
          margin: 0 auto 32px auto;
          max-width: 900px;
        }
        .section-title {
          color: #1a237e;
          border-bottom: 2px solid #1a237e;
          padding-bottom: 5px;
          margin-bottom: 15px;
          font-size: 1.3rem;
        }
        table {
          width: 100%;
          border-collapse: separate;
          border-spacing: 0;
          margin-bottom: 20px;
        }
        th, td {
          padding: 14px 12px;
          text-align: left;
        }
        th {
          background-color: #f5f5f5;
          font-weight: bold;
          color: #232c7c;
          font-size: 1rem;
          border-bottom: 2px solid #e0e0e0;
        }
        td {
          border-bottom: 1px solid #e0e0e0;
          font-size: 0.98rem;
        }
        .amount {
          text-align: right;
          font-variant-numeric: tabular-nums;
        }
        .status {
          padding: 4px 16px;
          border-radius: 16px;
          font-size: 0.98rem;
          font-weight: 600;
          display: inline-block;
        }
        .status-paid {
          background-color: #e8f5e9;
          color: #2e7d32;
        }
        .status-unpaid {
          background-color: #ffebee;
          color: #c62828;
        }
        .status-partial {
          background-color: #e3f2fd;
          color: #1565c0;
        }
        .footer {
          margin-top: 30px;
          text-align: center;
          color: #666;
          font-size: 12px;
        }
      </style>
    </head>
    <body>
      <div class="header">
        <div class="header-title">Event Details</div>
        <div class="header-details">
          <div class="detail"><span class="label">Family Head:</span> $familyHeadName</div>
          ${familyId != null ? '<div class="detail"><span class="label">Family ID:</span> $familyId</div>' : ''}
          ${unit != null ? '<div class="detail"><span class="label">Unit:</span> $unit</div>' : ''}
          <div class="detail"><span class="label">Generated Date:</span> ${dateFormat.format(DateTime.now())}</div>
        </div>
      </div>
  ''';

  final sections = <String>[];

  if (includePaid && paidEvents.isNotEmpty) {
    sections.add('''
      <div class="section">
        <h2 class="section-title">Paid Events</h2>
        <table>
          <tr>
            <th>Event Name</th>
            <th>Date</th>
            <th>Amount</th>
            <th>Status</th>
          </tr>
          ${paidEvents.map((event) => '''
            <tr>
              <td>${event['eventName']}</td>
              <td>${dateFormat.format(event['eventDate'])}</td>
              <td class="amount">${currencyFormat.format(event['totalAmount'])}</td>
              <td><span class="status status-paid">Paid</span></td>
            </tr>
          ''').join('')}
        </table>
      </div>
    ''');
  }

  if (includePartial && partialEvents.isNotEmpty) {
    sections.add('''
      <div class="section">
        <h2 class="section-title">Partially Paid Events</h2>
        <table>
          <tr>
            <th>Event Name</th>
            <th>Date</th>
            <th>Total Amount</th>
            <th>Paid Amount</th>
            <th>Remaining</th>
            <th>Status</th>
          </tr>
          ${partialEvents.map((event) => '''
            <tr>
              <td>${event['eventName']}</td>
              <td>${dateFormat.format(event['eventDate'])}</td>
              <td class="amount">${currencyFormat.format(event['totalAmount'])}</td>
              <td class="amount">${currencyFormat.format(event['paid'])}</td>
              <td class="amount">${currencyFormat.format(event['remaining'])}</td>
              <td><span class="status status-partial">Partial</span></td>
            </tr>
          ''').join('')}
        </table>
      </div>
    ''');
  }

  if (includeUnpaid && unpaidEvents.isNotEmpty) {
    sections.add('''
      <div class="section">
        <h2 class="section-title">Unpaid Events</h2>
        <table>
          <tr>
            <th>Event Name</th>
            <th>Date</th>
            <th>Amount</th>
            <th>Status</th>
          </tr>
          ${unpaidEvents.map((event) => '''
            <tr>
              <td>${event['eventName']}</td>
              <td>${dateFormat.format(event['eventDate'])}</td>
              <td class="amount">${currencyFormat.format(event['totalAmount'])}</td>
              <td><span class="status status-unpaid">Unpaid</span></td>
            </tr>
          ''').join('')}
        </table>
      </div>
    ''');
  }

  final summary = '''
    <div class="summary">
      <h2>Financial Summary</h2>
      <p><strong>Total Amount Due:</strong> ${currencyFormat.format(familyDebt)}</p>
    </div>
  ''';

  final footer = '''
    <div class="footer">
      <p>Generated on ${dateFormat.format(DateTime.now())}</p>
    </div>
  ''';

  final fullHtml =
      html + sections.join('') + summary + footer + '</body></html>';

  final directory = await getApplicationDocumentsDirectory();
  final file = File('${directory.path}/family_event_list.html');
  await file.writeAsString(fullHtml);
  return file.path;
}
