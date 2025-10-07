import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

Future<String> generateMemberProfileHtml({
  required String familyId,
  required String headName,
  required String address,
  required List<Map<String, dynamic>> receipts,
  String? unit,
}) async {
  final currencyFormat = NumberFormat.currency(symbol: '₹', decimalDigits: 2);
  final dateFormat = DateFormat('dd/MM/yyyy');

  final html = '''
<!DOCTYPE html>
<html lang="ml">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Member Profile - $familyId</title>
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
        .family-details {
            margin: 20px 0;
            padding: 15px;
            border: 1px solid #e0e0e0;
            border-radius: 8px;
            background-color: #fafafa;
            display: flex;
            align-items: center;
            gap: 20px;
        }
        .family-details h1 {
            margin: 0;
            font-size: 20px;
            color: #333;
            flex: 1;
        }
        .family-id {
            display: inline-block;
            padding: 4px 12px;
            background-color: #f0f0f0;
            border-radius: 4px;
            color: #666;
            white-space: nowrap;
        }
        .address {
            color: #666;
            flex: 2;
            text-align: right;
        }
        .unit {
            display: inline-block;
            padding: 4px 12px;
            background-color: #e3f2fd;
            border-radius: 4px;
            color: #1565c0;
            margin-left: 10px;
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
            background-color: #f8f9fa;
            font-weight: bold;
            color: #1a237e;
        }
        tr:nth-child(even) {
            background-color: #f8f9fa;
        }
        tr:hover {
            background-color: #f5f5f5;
        }
        .amount {
            text-align: right;
        }
        .credit {
            color: #2e7d32;
        }
        .balance {
            text-align: right;
        }
        .balance.positive {
            color: #c62828;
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
        <div class="title">S.N.D.P Br.No:1518 - തോട്ടയ്ക്കാട്</div>
        <div class="subtitle">പേരേട്</div>
        
        <div class="family-details">
            <h1>$headName</h1>
            <div class="family-id">ID: $familyId</div>
            ${unit != null ? '<div class="unit">$unit</div>' : ''}
            ${address.isNotEmpty ? '<div class="address">$address</div>' : ''}
        </div>

        <table>
            <thead>
                <tr>
                    <th style="width: 5%">SNo</th>
                    <th style="width: 15%">തിയതി</th>
                    <th style="width: 15%">രസീത്</th>
                    <th style="width: 25%">ഇനവിവരം</th>
                    <th style="width: 15%" class="amount">വരേണ്ട തുക</th>
                    <th style="width: 12.5%" class="amount">ലഭിച്ച തൂക</th>
                    <th style="width: 12.5%" class="amount">ബാക്കി</th>
                </tr>
            </thead>
            <tbody>
                ${receipts.asMap().entries.map((entry) {
    final index = entry.key;
    final receipt = entry.value;
    final balance =
        (receipt['total_amount'] ?? 0) - (receipt['credit_amount'] ?? 0);

    return '''
                <tr>
                    <td>${index + 1}</td>
                    <td>${receipt['date'] != null ? dateFormat.format(DateTime.parse(receipt['date'])) : 'N/A'}</td>
                    <td>${receipt['book_no'] ?? ''}/${receipt['leaf_no'] ?? ''}</td>
                    <td>${receipt['event_name'] ?? 'Unknown'}</td>
                    <td class="amount">${currencyFormat.format(receipt['total_amount'] ?? 0)}</td>
                    <td class="amount credit">${currencyFormat.format(receipt['credit_amount'] ?? 0)}</td>
                    <td class="amount balance ${balance > 0 ? 'positive' : ''}">${currencyFormat.format(balance)}</td>
                </tr>
                ''';
  }).join('')}
            </tbody>
        </table>
    </div>
</body>
</html>
''';

  // Save HTML to a temporary file
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}/member_profile_$familyId.html');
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
