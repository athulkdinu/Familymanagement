class Event {
  final int? eventId;
  final String eventName;
  final DateTime eventDate;
  final double costPerFamily;
  final bool isCommonReceiptEvent;
  final int converted;

  Event({
    this.eventId,
    required this.eventName,
    required this.eventDate,
    required this.costPerFamily,
    this.isCommonReceiptEvent = false,
    this.converted = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'event_id': eventId,
      'event_name': eventName,
      'event_date': eventDate.toIso8601String(),
      'cost_per_family': costPerFamily,
      'is_common_receipt_event': isCommonReceiptEvent ? 1 : 0,
      'converted': converted,
    };
  }

  factory Event.fromMap(Map<String, dynamic> map) {
    return Event(
      eventId: map['event_id'],
      eventName: map['event_name'],
      eventDate: DateTime.parse(map['event_date']),
      costPerFamily: map['cost_per_family'],
      isCommonReceiptEvent: map['is_common_receipt_event'] == 1,
      converted: map['converted'] ?? 0,
    );
  }
}

class EventAssignment {
  final int? assignmentId;
  final String familyId;
  final int eventId;
  final String eventName;
  final bool isPaid;
  final double remaining;

  EventAssignment({
    this.assignmentId,
    required this.familyId,
    required this.eventId,
    required this.eventName,
    this.isPaid = false,
    required this.remaining,
  });

  Map<String, dynamic> toMap() {
    return {
      'assignment_id': assignmentId,
      'family_id': familyId,
      'event_id': eventId,
      'event_name': eventName,
      'is_paid': isPaid ? 1 : 0,
      'remaining': remaining,
    };
  }

  factory EventAssignment.fromMap(Map<String, dynamic> map) {
    return EventAssignment(
      assignmentId: map['assignment_id'],
      familyId: map['family_id'],
      eventId: map['event_id'],
      eventName: map['event_name'],
      isPaid: map['is_paid'] == 1,
      remaining: map['remaining'] as double,
    );
  }
}

class EventParticipation {
  final int? id;
  final int eventId;
  final String familyId;
  final bool hasPaid;

  EventParticipation({
    this.id,
    required this.eventId,
    required this.familyId,
    this.hasPaid = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'event_id': eventId,
      'family_id': familyId,
      'has_paid': hasPaid ? 1 : 0,
    };
  }

  factory EventParticipation.fromMap(Map<String, dynamic> map) {
    return EventParticipation(
      id: map['id'],
      eventId: map['event_id'],
      familyId: map['family_id'],
      hasPaid: map['has_paid'] == 1,
    );
  }
}
