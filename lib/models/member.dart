class Member {
  final int? memberId;
  final String familyId;
  final String memberName;
  final String? gender;
  final String? contact;
  final String? job;
  final String? relation;
  final DateTime? dob;
  final String? bloodGroup;
  final String? education;

  Member({
    this.memberId,
    required this.familyId,
    required this.memberName,
    this.gender,
    this.contact,
    this.job,
    this.relation,
    this.dob,
    this.bloodGroup,
    this.education,
  });

  Map<String, dynamic> toMap() {
    return {
      'member_id': memberId,
      'family_id': familyId,
      'member_name': memberName,
      'gender': gender,
      'contact': contact,
      'job': job,
      'relation': relation,
      'dob': dob?.toIso8601String(),
      'blood_group': bloodGroup,
      'education': education,
    };
  }

  factory Member.fromMap(Map<String, dynamic> map) {
    return Member(
      memberId: map['member_id'],
      familyId: map['family_id'],
      memberName: map['member_name'],
      gender: map['gender'],
      contact: map['contact'],
      job: map['job'],
      relation: map['relation'],
      dob: map['dob'] != null ? DateTime.parse(map['dob']) : null,
      bloodGroup: map['blood_group'],
      education: map['education'],
    );
  }
}
