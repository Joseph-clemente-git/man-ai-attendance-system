class Student {
  final int? id;
  final String lrn;
  final String firstName;
  final String lastName;
  final String middleName;
  final String suffix;
  final String grade;
  final String section;
  final String sex;
  final bool active;

  const Student({
    this.id,
    required this.lrn,
    required this.firstName,
    required this.lastName,
    this.middleName = '',
    this.suffix = '',
    required this.grade,
    required this.section,
    this.sex = '',
    this.active = true,
  });

  String get fullName {
    final mi = middleName.trim().isEmpty ? '' : ' ${middleName.trim()[0]}.';
    final suf = suffix.trim().isEmpty ? '' : ' ${suffix.trim()}';
    return '$lastName, $firstName$mi$suf';
  }

  /// Payload embedded in the student's QR code.
  String get qrData => 'MANAI|$lrn';

  /// Extracts the LRN from a scanned QR payload, or null if it is not a
  /// Man-ai student QR.
  static String? lrnFromQr(String raw) {
    final value = raw.trim();
    if (value.startsWith('MANAI|')) return value.substring(6).trim();
    return null;
  }

  Student copyWith({
    int? id,
    String? lrn,
    String? firstName,
    String? lastName,
    String? middleName,
    String? suffix,
    String? grade,
    String? section,
    String? sex,
    bool? active,
  }) {
    return Student(
      id: id ?? this.id,
      lrn: lrn ?? this.lrn,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      middleName: middleName ?? this.middleName,
      suffix: suffix ?? this.suffix,
      grade: grade ?? this.grade,
      section: section ?? this.section,
      sex: sex ?? this.sex,
      active: active ?? this.active,
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'lrn': lrn,
        'first_name': firstName,
        'last_name': lastName,
        'middle_name': middleName,
        'suffix': suffix,
        'grade': grade,
        'section': section,
        'sex': sex,
        'active': active ? 1 : 0,
      };

  factory Student.fromMap(Map<String, Object?> map) => Student(
        id: map['id'] as int?,
        lrn: map['lrn'] as String,
        firstName: map['first_name'] as String,
        lastName: map['last_name'] as String,
        middleName: (map['middle_name'] as String?) ?? '',
        suffix: (map['suffix'] as String?) ?? '',
        grade: map['grade'] as String,
        section: map['section'] as String,
        sex: (map['sex'] as String?) ?? '',
        active: (map['active'] as int? ?? 1) == 1,
      );
}
