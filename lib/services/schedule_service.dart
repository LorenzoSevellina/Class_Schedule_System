import '../database/database_helper.dart';
import '../models/schedule_model.dart';
import '../constants/schedule_constants.dart';

class ScheduleService {
  static final ScheduleService instance = ScheduleService._init();
  ScheduleService._init();

  //Fetch all schedules 
  Future<List<ScheduleModel>> getSchedules({
    String? schoolYear,
    String? semester,
  }) async {
    final db = await DatabaseHelper.instance.database;

    final List<String> whereClauses = [];
    final List<dynamic> whereArgs = [];

    if (schoolYear != null && schoolYear != 'All') {
      whereClauses.add('s.school_year = ?');
      whereArgs.add(schoolYear);
    }
    if (semester != null && semester != 'All') {
      whereClauses.add('s.semester = ?');
      whereArgs.add(semester);
    }

    final whereSql =
        whereClauses.isEmpty ? '' : 'WHERE ${whereClauses.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT 
        s.*,
        sub.subject_name,
        sub.units,
        inst.name AS instructor_name,
        r.room_name,
        CASE 
          WHEN sec.grade_level IS NOT NULL AND sec.grade_level != '' 
          THEN sec.grade_level || ' - ' || sec.section_name
          ELSE sec.section_name
        END AS section_name
      FROM schedules s
      LEFT JOIN subjects sub ON s.subject_code = sub.subject_code
      LEFT JOIN instructors inst ON s.instructor_id = inst.instructor_id
      LEFT JOIN rooms r ON s.room_id = r.room_id
      LEFT JOIN sections sec ON s.section_id = sec.section_id
      $whereSql
      ORDER BY s.school_year DESC, s.semester ASC, s.day ASC, s.start_time ASC
    ''', whereArgs);

    return rows.map((row) => ScheduleModel.fromMap(row)).toList();
  }

  //Expands day pattern strings
  static const _dayNameCodes = {
    'monday': 'M',
    'tuesday': 'T',
    'wednesday': 'W',
    'thursday': 'TH',
    'friday': 'F',
    'saturday': 'S',
    'sunday': 'SU',
  };

  static Set<String> _expandDays(String dayPattern) {
    final lower = dayPattern.toLowerCase();

    // Full names, e.g. "Monday / Wednesday / Friday" or "Tuesday".
    if (RegExp(r'[a-z]{4,}').hasMatch(lower)) {
      final days = <String>{};
      _dayNameCodes.forEach((name, code) {
        if (lower.contains(name)) days.add(code);
      });
      return days;
    }

    // Old short codes, e.g. "MWF", "TTH".
    final normalized = dayPattern.toUpperCase().trim();
    final Set<String> days = {};
    int i = 0;
    while (i < normalized.length) {
      if (i + 1 < normalized.length && normalized.substring(i, i + 2) == 'TH') {
        days.add('TH');
        i += 2;
      } else {
        days.add(normalized[i]);
        i += 1;
      }
    }
    return days;
  }

  static bool _daysOverlap(String dayA, String dayB) {
    final setA = _expandDays(dayA);
    final setB = _expandDays(dayB);
    return setA.intersection(setB).isNotEmpty;
  }

  static int _toMinutes(String hhmm) {
    final parts = hhmm.split(':');
    return int.parse(parts[0]) * 60 + int.parse(parts[1]);
  }

  static bool _timesOverlap(
    String startA,
    String endA,
    String startB,
    String endB,
  ) {
    final sA = _toMinutes(startA);
    final eA = _toMinutes(endA);
    final sB = _toMinutes(startB);
    final eB = _toMinutes(endB);
    return sA < eB && eA > sB;
  }

  Future<List<String>> validateSchedule(
    ScheduleModel candidate, {
    int? ignoreScheduleId,
  }) async {
    final List<String> conflicts = [];
    final db = await DatabaseHelper.instance.database;

    //Check Room Maintenance status
    final roomRows = await db.query(
      'rooms',
      where: 'room_id = ?',
      whereArgs: [candidate.roomId],
    );
    if (roomRows.isNotEmpty && roomRows.first['status'] == 'Maintenance') {
      conflicts.add(
        'Room Unavailable: ${roomRows.first['room_name']} is currently under Maintenance.',
      );
    }

    // The section must belong to the subject's department (General Education
    // subjects can go to any section).
    final subjectRows = await db.query(
      'subjects',
      columns: ['department'],
      where: 'subject_code = ?',
      whereArgs: [candidate.subjectCode],
    );
    final sectionRows = await db.query(
      'sections',
      columns: ['section_name', 'department'],
      where: 'section_id = ?',
      whereArgs: [candidate.sectionId],
    );
    if (subjectRows.isNotEmpty && sectionRows.isNotEmpty) {
      final subjectDept = subjectRows.first['department'] as String;
      final sectionDept = sectionRows.first['department'] as String?;
      if (!ScheduleConstants.sectionAcceptsSubject(
        sectionDepartment: sectionDept,
        subjectDepartment: subjectDept,
      )) {
        conflicts.add(
          'Department Mismatch: ${candidate.subjectCode} is a $subjectDept subject, '
          'but ${sectionRows.first['section_name']} belongs to $sectionDept.',
        );
      }
    }

    //Get existing schedules in the same Semester & School Year
    final existingSchedules = await getSchedules(
      schoolYear: candidate.schoolYear,
      semester: candidate.semester,
    );

    for (final existing in existingSchedules) {
      if (ignoreScheduleId != null &&
          existing.scheduleId == ignoreScheduleId) {
        continue;
      }

      if (!_daysOverlap(candidate.day, existing.day)) continue;
      if (!_timesOverlap(
        candidate.startTime,
        candidate.endTime,
        existing.startTime,
        existing.endTime,
      )) {
        continue;
      }

      final timeLabel =
          '${ScheduleConstants.normalizeDay(existing.day)} ${existing.startTime}-${existing.endTime}';

      if (existing.subjectCode == candidate.subjectCode &&
          existing.sectionId == candidate.sectionId &&
          ScheduleConstants.normalizeDay(existing.day) ==
              ScheduleConstants.normalizeDay(candidate.day) &&
          existing.startTime == candidate.startTime) {
        conflicts.add(
          'Duplicate Schedule: ${existing.subjectCode} for ${existing.sectionName} is already scheduled on $timeLabel.',
        );
        continue;
      }

      if (existing.instructorId == candidate.instructorId) {
        conflicts.add(
          'Teacher Conflict: ${existing.instructorName} is already teaching ${existing.subjectCode} (${existing.sectionName}) in ${existing.roomName} on $timeLabel.',
        );
      }

      if (existing.roomId == candidate.roomId) {
        conflicts.add(
          'Room Conflict: ${existing.roomName} is already occupied by ${existing.subjectCode} (${existing.sectionName}) on $timeLabel.',
        );
      }

      if (existing.sectionId == candidate.sectionId) {
        conflicts.add(
          'Section Conflict: ${existing.sectionName} already has ${existing.subjectCode} with ${existing.instructorName} on $timeLabel.',
        );
      }
    }

    return conflicts;
  }

  /// Scans saved schedules (same semester + school year only) and returns every
  /// teacher, room and section clash. Pure function so it can be unit tested.
  static List<ScheduleConflict> detectConflicts(List<ScheduleModel> schedules) {
    final conflicts = <ScheduleConflict>[];
    for (int i = 0; i < schedules.length; i++) {
      for (int j = i + 1; j < schedules.length; j++) {
        final a = schedules[i];
        final b = schedules[j];
        if (a.semester != b.semester || a.schoolYear != b.schoolYear) continue;
        if (!_daysOverlap(a.day, b.day)) continue;
        if (!_timesOverlap(a.startTime, a.endTime, b.startTime, b.endTime)) {
          continue;
        }
        if (a.instructorId == b.instructorId) {
          conflicts.add(ScheduleConflict(
              type: ConflictType.teacher, first: a, second: b));
        }
        if (a.roomId == b.roomId) {
          conflicts.add(
              ScheduleConflict(type: ConflictType.room, first: a, second: b));
        }
        if (a.sectionId == b.sectionId) {
          conflicts.add(ScheduleConflict(
              type: ConflictType.section, first: a, second: b));
        }
      }
    }
    return conflicts;
  }

  Future<List<ScheduleConflict>> getAllConflicts({
    String? schoolYear,
    String? semester,
  }) async {
    final schedules =
        await getSchedules(schoolYear: schoolYear, semester: semester);
    return detectConflicts(schedules);
  }

  Future<void> insertSchedule(ScheduleModel schedule) async {
    final db = await DatabaseHelper.instance.database;
    await db.insert('schedules', schedule.toMap());
  }

  Future<void> updateSchedule(ScheduleModel schedule) async {
    final db = await DatabaseHelper.instance.database;
    await db.update(
      'schedules',
      schedule.toMap(),
      where: 'schedule_id = ?',
      whereArgs: [schedule.scheduleId],
    );
  }

  Future<void> deleteSchedule(int scheduleId) async {
    final db = await DatabaseHelper.instance.database;
    await db.delete(
      'schedules',
      where: 'schedule_id = ?',
      whereArgs: [scheduleId],
    );
  }
}

enum ConflictType { teacher, room, section }

class ScheduleConflict {
  final ConflictType type;
  final ScheduleModel first;
  final ScheduleModel second;

  const ScheduleConflict({
    required this.type,
    required this.first,
    required this.second,
  });

  String get label {
    switch (type) {
      case ConflictType.teacher:
        return 'Teacher Conflict';
      case ConflictType.room:
        return 'Room Conflict';
      case ConflictType.section:
        return 'Section Conflict';
    }
  }

  /// The shared resource that clashes (teacher, room or section name).
  String get resourceName {
    switch (type) {
      case ConflictType.teacher:
        return first.instructorName ?? 'Teacher #${first.instructorId}';
      case ConflictType.room:
        return first.roomName ?? 'Room #${first.roomId}';
      case ConflictType.section:
        return first.sectionName ?? 'Section #${first.sectionId}';
    }
  }
}
