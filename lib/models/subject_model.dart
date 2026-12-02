class SubjectModel {
  final String subjectCode;
  final String subjectName;
  final int units;
  final String department;
  final String? description;

  SubjectModel({
    required this.subjectCode,
    required this.subjectName,
    required this.units,
    required this.department,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'subject_code': subjectCode,
      'subject_name': subjectName,
      'units': units,
      'department': department,
      'description': description,
    };
  }

  factory SubjectModel.fromMap(Map<String, dynamic> map) {
    return SubjectModel(
      subjectCode: map['subject_code'] as String,
      subjectName: map['subject_name'] as String,
      units: map['units'] as int, 
      department: map['department'] as String,
      description: map['description'] as String?,
    );
  }

  SubjectModel copyWith({
    String? subjectCode,
    String? subjectName,
    int? units,
    String? department,
    String? description,
  }) {
    return SubjectModel(
      subjectCode: subjectCode ?? this.subjectCode,
      subjectName: subjectName ?? this.subjectName,
      units: units ?? this.units,
      department: department ?? this.department,
      description: description ?? this.description,
    );
  }
}