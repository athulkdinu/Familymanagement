class DailySummary {
  final DateTime date;
  final double incoming;
  final double expense;
  final double difference;
  final double netBalance;

  DailySummary({
    required this.date,
    required this.incoming,
    required this.expense,
    required this.netBalance,
  }) : difference = incoming - expense;

  Map<String, dynamic> toMap() {
    return {
      'date': date.toIso8601String(),
      'incoming': incoming,
      'expense': expense,
      'net_balance': netBalance,
    };
  }

  factory DailySummary.fromMap(Map<String, dynamic> map) {
    return DailySummary(
      date: DateTime.parse(map['date']),
      incoming: map['incoming'],
      expense: map['expense'],
      netBalance: map['net_balance'],
    );
  }
}
