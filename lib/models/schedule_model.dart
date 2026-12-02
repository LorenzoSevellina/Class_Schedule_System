class ScheduleModel {
  final int? scheduleId;
  final String subjectCode;
  final int instructorId;
  final int roomId;
  final int sectionId;
  final String day;        
  final String startTime;  
  final String endTime;    
  final String semester;   
  final String schoolYear; 

  final String? subjectName;
  final int? subjectUnits;
  final String? instructorName;
  final String? roomName;
  final String? sectionName;

  ScheduleModel({
    this.scheduleId,
    required this.subjectCode,
    required this.instructorId,
    required this.roomId,
    required this.sectionId,
    required this.day,
    required this.startTime,
    required this.endTime,
    required this.semester,
    required this.schoolYear,
    this.subjectName,
    this.subjectUnits,
    this.instructorName,
    this.roomName,
    this.sectionName,
  });

  Map<String, dynamic> toMap() {
    return {
      if (scheduleId != null) 'schedule_id': scheduleId,
      'subject_code': subjectCode,
      'instructor_id': instructorId,
      'room_id': roomId,
      'section_id': sectionId,
      'day': day,
      'start_time': startTime,
      'end_time': endTime,
      'semester': semester,
      'school_year': schoolYear,
    };
  }

  factory ScheduleModel.fromMap(Map<String, dynamic> map) {
    return ScheduleModel(
      scheduleId: map['schedule_id'] as int?,
      subjectCode: map['subject_code'] as String,
      instructorId: map['instructor_id'] as int,
      roomId: map['room_id'] as int,
      sectionId: map['section_id'] as int,
      day: map['day'] as String,
      startTime: map['start_time'] as String,
      endTime: map['end_time'] as String,
      semester: map['semester'] as String,
      schoolYear: map['school_year'] as String,
      subjectName: map['subject_name'] as String?,
      subjectUnits: map['units'] as int?,
      instructorName: map['instructor_name'] as String?,
      roomName: map['room_name'] as String?,
      sectionName: map['section_name'] as String?,
    );
  }

  ScheduleModel copyWith({
    int? scheduleId,
    String? subjectCode,
    int? instructorId,
    int? roomId,
    int? sectionId,
    String? day,
    String? startTime,
    String? endTime,
    String? semester,
    String? schoolYear,
    String? subjectName,
    int? subjectUnits,
    String? instructorName,
    String? roomName,
    String? sectionName,
  }) {
    return ScheduleModel(
      scheduleId: scheduleId ?? this.scheduleId,
      subjectCode: subjectCode ?? this.subjectCode,
      instructorId: instructorId ?? this.instructorId,
      roomId: roomId ?? this.roomId,
      sectionId: sectionId ?? this.sectionId,
      day: day ?? this.day,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      semester: semester ?? this.semester,
      schoolYear: schoolYear ?? this.schoolYear,
      subjectName: subjectName ?? this.subjectName,
      subjectUnits: subjectUnits ?? this.subjectUnits,
      instructorName: instructorName ?? this.instructorName,
      roomName: roomName ?? this.roomName,
      sectionName: sectionName ?? this.sectionName,
    );
  }
}