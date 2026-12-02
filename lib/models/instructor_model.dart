class InstructorModel {
  final int? instructorId;
  final String name;
  final String department;
  final String? availability;
  final List<String> teachableSubjectCodes; 

  InstructorModel({
    this.instructorId,
    required this.name,
    required this.department,
    this.availability,
    this.teachableSubjectCodes = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      if (instructorId != null) 'instructor_id': instructorId,
      'name': name,
      'department': department,
      'availability': availability,
    };
  }

  factory InstructorModel.fromMap(
    Map<String, dynamic> map, {
    List<String> teachableSubjectCodes = const [],
  }) {
    return InstructorModel(
      instructorId: map['instructor_id'] as int?,
      name: map['name'] as String,
      department: map['department'] as String,
      availability: map['availability'] as String?,
      teachableSubjectCodes: teachableSubjectCodes,
    );
  }

  InstructorModel copyWith({
    int? instructorId,
    String? name,
    String? department,
    String? availability,
    List<String>? teachableSubjectCodes,
  }) {
    return InstructorModel(
      instructorId: instructorId ?? this.instructorId,
      name: name ?? this.name,
      department: department ?? this.department,
      availability: availability ?? this.availability,
      teachableSubjectCodes:
          teachableSubjectCodes ?? this.teachableSubjectCodes,
    );
  }
}