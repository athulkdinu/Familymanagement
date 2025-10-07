class Expense {
  final int? expenseId;
  final String name;
  final String voucherNo;
  final String description;
  final double amount;
  final DateTime date;
  final String? chequeNo;

  Expense({
    this.expenseId,
    required this.name,
    required this.voucherNo,
    required this.description,
    required this.amount,
    DateTime? date,
    this.chequeNo,
  }) : date = date ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'expense_id': expenseId,
      'name': name,
      'voucher_no': voucherNo,
      'description': description,
      'amount': amount,
      'date': date.toIso8601String(),
      'cheque_no': chequeNo,
    };
  }

  factory Expense.fromMap(Map<String, dynamic> map) {
    return Expense(
      expenseId: map['expense_id'],
      name: map['name'],
      voucherNo: map['voucher_no'],
      description: map['description'],
      amount: map['amount'],
      date: DateTime.parse(map['date']),
      chequeNo: map['cheque_no'],
    );
  }
}
