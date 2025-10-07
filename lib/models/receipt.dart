class CommonReceipt {
  final int? receiptId;
  final String familyId;
  final String? payerName;
  final String? eventName;
  final double amount;
  final DateTime date;
  final String bookNo;
  final String leafNo;
  final String paymentMode;
  final String? chequeNo;

  CommonReceipt({
    this.receiptId,
    required this.familyId,
    this.payerName,
    this.eventName,
    required this.amount,
    DateTime? date,
    required this.bookNo,
    required this.leafNo,
    this.paymentMode = 'Cash',
    this.chequeNo,
  }) : date = date ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'receipt_id': receiptId,
      'family_id': familyId,
      'payer_name': payerName,
      'event_name': eventName,
      'amount': amount,
      'date': date.toIso8601String(),
      'book_no': bookNo,
      'leaf_no': leafNo,
      'payment_mode': paymentMode,
      'cheque_no': chequeNo,
    };
  }

  factory CommonReceipt.fromMap(Map<String, dynamic> map) {
    return CommonReceipt(
      receiptId: map['receipt_id'],
      familyId: map['family_id'],
      payerName: map['payer_name'],
      eventName: map['event_name'],
      amount: map['amount'],
      date: DateTime.parse(map['date']),
      bookNo: map['book_no'],
      leafNo: map['leaf_no'],
      paymentMode: map['payment_mode'] ?? 'Cash',
      chequeNo: map['cheque_no'],
    );
  }
}

class MemberReceipt {
  final int? receiptId;
  final String familyId;
  final String familyName;
  final String memberName;
  final int eventId;
  final String eventName;
  final double amount;
  final DateTime date;
  final String bookNo;
  final String leafNo;
  final String paymentMode;

  MemberReceipt({
    this.receiptId,
    required this.familyId,
    required this.familyName,
    required this.memberName,
    required this.eventId,
    required this.eventName,
    required this.amount,
    DateTime? date,
    required this.bookNo,
    required this.leafNo,
    this.paymentMode = 'Cash',
  }) : date = date ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'receipt_id': receiptId,
      'family_id': familyId,
      'family_name': familyName,
      'member_name': memberName,
      'event_id': eventId,
      'event_name': eventName,
      'amount': amount,
      'date': date.toIso8601String(),
      'book_no': bookNo,
      'leaf_no': leafNo,
      'payment_mode': paymentMode,
    };
  }

  factory MemberReceipt.fromMap(Map<String, dynamic> map) {
    return MemberReceipt(
      receiptId: map['receipt_id'],
      familyId: map['family_id'],
      familyName: map['family_name'],
      memberName: map['member_name'],
      eventId: map['event_id'],
      eventName: map['event_name'],
      amount: map['amount'],
      date: DateTime.parse(map['date']),
      bookNo: map['book_no'],
      leafNo: map['leaf_no'],
      paymentMode: map['payment_mode'] ?? 'Cash',
    );
  }
}
