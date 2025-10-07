import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

Future<String> generateAdvancedSearchHtml({
  required List<Map<String, dynamic>> searchResults,
  required Map<String, dynamic> searchCriteria,
}) async {
  final html = '''
<!DOCTYPE html>
<html lang="ml">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Advanced Search Results</title>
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
            margin-bottom: 20px;
        }
        .search-criteria {
            background-color: #f8f9fa;
            padding: 15px;
            border-radius: 5px;
            margin-bottom: 20px;
            border: 1px solid #ddd;
        }
        .search-criteria h2 {
            margin-top: 0;
            color: #444;
            font-size: 1.2em;
        }
        .criteria-grid {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 10px;
        }
        .criteria-item {
            margin-bottom: 5px;
        }
        .criteria-label {
            font-weight: bold;
            color: #666;
        }
        table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 20px;
            font-size: 0.9em;
        }
        th, td {
            padding: 12px;
            text-align: left;
            border: 1px solid #ddd;
        }
        th {
            background-color: #f8f9fa;
            font-weight: bold;
            position: sticky;
            top: 0;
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
        .head-row {
            background-color: #e3f2fd !important;
        }
        .member-row {
            background-color: #f1f8e9 !important;
        }
        .status-badge {
            padding: 4px 8px;
            border-radius: 12px;
            font-size: 0.8em;
            font-weight: bold;
        }
        .head-badge {
            background-color: #bbdefb;
            color: #1565c0;
        }
        .member-badge {
            background-color: #dcedc8;
            color: #2e7d32;
        }
        .debt-positive {
            color: #d32f2f;
            font-weight: bold;
        }
        .debt-negative {
            color: #388e3c;
            font-weight: bold;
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
            .search-criteria {
                break-inside: avoid;
            }
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>എസ്‌.എൻ‌.ഡി.പി. യോഗം 1518-ാം നമ്പർ ശാഖ</h1>
        
        
        <!--div class="search-criteria">
            <h2>തിരയൽ മാനദണ്ഡങ്ങൾ</h2>
            <div class="criteria-grid">
                ${_buildSearchCriteriaHtml(searchCriteria)}
            </div>
        </div-->

        <table>
            <thead>
                <tr>
                    <th>പേര്</th>
                    <!--<th>ബന്ധം</th>--> 
                    <th>കുടുംബ ഐഡി</th>
                    <th>ലിംഗഭേദം</th>
                    <th>വയസ്സ്</th>
                    <th>തൊഴിൽ</th>
                    <th>രക്തഗ്രൂപ്പ്</th>
                    <th>വിദ്യാഭ്യാസം</th>
                    <th>ഫോൺ</th>
                    <th>ജനനതീയതി</th>
                    <th>ബാലൻസ്</th>
                </tr>
            </thead>
            <tbody>
                ${searchResults.map((item) => '''
                <tr class="${item['type'] == 'head' ? 'head-row' : 'member-row'}">
                    <td>${item['name']}</td>
                    <!--<td>
                        <span class="status-badge ${item['type'] == 'head' ? 'head-badge' : 'member-badge'}">
                            ${item['relation'] ?? 'Unknown'}
                        </span>
                    </td-->
                    <td>${item['family_id']}</td>
                    <td>${item['gender'] ?? '-'}</td>
                    <td>${item['age'] ?? '-'}</td>
                    <td>${item['job'] ?? '-'}</td>
                    <td>${item['blood_group'] ?? '-'}</td>
                    <td>${item['education'] ?? '-'}</td>
                    <td>${item['contact'] ?? '-'}</td>
                    <td>${item['dob'] != null ? _formatDate(item['dob']) : '-'}</td>
                    <td class="balance ${item['debt'] != null && item['debt'] > 0 ? 'debt-positive' : 'debt-negative'}">
                        ${item['debt'] != null ? _formatCurrency(item['debt']) : '-'}
                    </td>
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
  final file = File('${directory.path}/advanced_search_results.html');
  await file.writeAsString(html);

  return file.path;
}

String _buildSearchCriteriaHtml(Map<String, dynamic> criteria) {
  final List<String> criteriaItems = [];

  if (criteria['searchQuery']?.isNotEmpty ?? false) {
    criteriaItems.add('''
      <div class="criteria-item">
        <span class="criteria-label">തിരയൽ:</span>
        <span>${criteria['searchQuery']}</span>
      </div>
    ''');
  }

  if (criteria['ageRange'] != null) {
    final ageRange = criteria['ageRange'] as RangeValues;
    criteriaItems.add('''
      <div class="criteria-item">
        <span class="criteria-label">വയസ്സ്:</span>
        <span>${ageRange.start.round()} - ${ageRange.end.round()} വയസ്സ്</span>
      </div>
    ''');
  }

  if (criteria['gender']?.isNotEmpty ?? false) {
    criteriaItems.add('''
      <div class="criteria-item">
        <span class="criteria-label">ലിംഗഭേദം:</span>
        <span>${criteria['gender']}</span>
      </div>
    ''');
  }

  if (criteria['bloodGroup']?.isNotEmpty ?? false) {
    criteriaItems.add('''
      <div class="criteria-item">
        <span class="criteria-label">രക്തഗ്രൂപ്പ്:</span>
        <span>${criteria['bloodGroup']}</span>
      </div>
    ''');
  }

  if (criteria['job']?.isNotEmpty ?? false) {
    criteriaItems.add('''
      <div class="criteria-item">
        <span class="criteria-label">തൊഴിൽ:</span>
        <span>${criteria['job']}</span>
      </div>
    ''');
  }

  if (criteria['education']?.isNotEmpty ?? false) {
    criteriaItems.add('''
      <div class="criteria-item">
        <span class="criteria-label">വിദ്യാഭ്യാസം:</span>
        <span>${criteria['education']}</span>
      </div>
    ''');
  }

  return criteriaItems.join('');
}

String _formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

String _formatCurrency(double amount) {
  return '₹${amount.toStringAsFixed(2)}';
}

Future<void> openHtmlInBrowser(String filePath) async {
  final uri = Uri.file(filePath);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  } else {
    throw 'Could not open $uri';
  }
}
