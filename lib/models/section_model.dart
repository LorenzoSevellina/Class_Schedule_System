class SectionModel {
  final int? sectionId;
  final String sectionName;
  final String gradeLevel;

  /// Department the section belongs to (null for older, unassigned sections).
  final String? department;

  SectionModel({
    this.sectionId,
    required this.sectionName,
    required this.gradeLevel,
    this.department,
  });

  Map<String, dynamic> toMap() {
    return {
      if (sectionId != null) 'section_id': sectionId,
      'section_name': sectionName,
      'grade_level': gradeLevel,
      'department': department,
    };
  }

  factory SectionModel.fromMap(Map<String, dynamic> map) {
    return SectionModel(
      sectionId: map['section_id'] as int?,
      sectionName: map['section_name'] as String,
      gradeLevel: map['grade_level'] as String,
      department: map['department'] as String?,
    );
  }

  SectionModel copyWith({
    int? sectionId,
    String? sectionName,
    String? gradeLevel,
    String? department,
  }) {
    return SectionModel(
      sectionId: sectionId ?? this.sectionId,
      sectionName: sectionName ?? this.sectionName,
      gradeLevel: gradeLevel ?? this.gradeLevel,
      department: department ?? this.department,
    );
  }
}
