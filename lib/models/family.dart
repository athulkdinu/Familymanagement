class Family {
  final String familyId;
  final String headName;
  final String? contact;
  final String? address;
  final String? job;
  final String? gender;
  final double debt;
  final double initialDebt;
  final double regDebt;
  final DateTime? dob;
  final String? bloodGroup;
  final String? education;
  final String? unit;
  final bool blocked;

  Family({
    required this.familyId,
    required this.headName,
    this.contact,
    this.address,
    this.job,
    this.gender,
    this.debt = 0,
    this.initialDebt = 0,
    this.regDebt = 0,
    this.dob,
    this.bloodGroup,
    this.education,
    this.unit,
    this.blocked = false,
  });

  Map<String, dynamic> toMap() {
    final map = {
      'family_id': familyId,
      'head_name': headName,
      'contact': contact,
      'address': address,
      'job': job,
      'gender': gender,
      'debt': debt,
      'initial_debt': initialDebt,
      'reg_debt': regDebt,
      'dob': dob?.toIso8601String(),
      'blood_group': bloodGroup,
      'education': education,
      'unit': unit,
      'blocked': blocked ? 1 : 0,
    };

    // Log the mapping
    print(
        'DEBUG - Family toMap - initialDebt: $initialDebt, mapped value: ${map['initial_debt']}');

    return map;
  }

  factory Family.fromMap(Map<String, dynamic> map) {
    return Family(
      familyId: map['family_id'],
      headName: map['head_name'],
      contact: map['contact'],
      address: map['address'],
      job: map['job'],
      gender: map['gender'],
      debt: map['debt'] ?? 0,
      initialDebt: map['initial_debt'] ?? 0,
      regDebt: map['reg_debt'] ?? 0,
      dob: map['dob'] != null ? DateTime.parse(map['dob']) : null,
      bloodGroup: map['blood_group'],
      education: map['education'],
      unit: map['unit'],
      blocked: (map['blocked'] ?? 0) == 1,
    );
  }
}
