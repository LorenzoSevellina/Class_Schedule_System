import 'package:flutter_test/flutter_test.dart';

import 'package:class_schedule_system/main.dart';
import 'package:class_schedule_system/models/schedule_model.dart';
import 'package:class_schedule_system/services/schedule_service.dart';

ScheduleModel _sched({
  int id = 1,
  String subject = 'CS101',
  int instructor = 1,
  int room = 1,
  int section = 1,
  String day = 'MWF',
  String start = '08:00',
  String end = '09:00',
  String semester = '1st Semester',
  String year = '2026-2027',
}) {
  return ScheduleModel(
    scheduleId: id,
    subjectCode: subject,
    instructorId: instructor,
    roomId: room,
    sectionId: section,
    day: day,
    startTime: start,
    endTime: end,
    semester: semester,
    schoolYear: year,
  );
}

void main() {
  testWidgets('App opens on the login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ClassSchedulingApp());
    expect(find.text('Sign In'), findsOneWidget);
  });

  group('ScheduleService.detectConflicts', () {
    test('finds no conflicts when nothing overlaps', () {
      final result = ScheduleService.detectConflicts([
        _sched(id: 1),
        _sched(id: 2, instructor: 2, room: 2, section: 2),
      ]);
      expect(result, isEmpty);
    });

    test('detects a teacher conflict', () {
      final result = ScheduleService.detectConflicts([
        _sched(id: 1, room: 1, section: 1),
        _sched(id: 2, room: 2, section: 2), // same teacher, same time
      ]);
      expect(result.length, 1);
      expect(result.first.type, ConflictType.teacher);
    });

    test('detects room and section conflicts', () {
      final result = ScheduleService.detectConflicts([
        _sched(id: 1, instructor: 1, room: 1, section: 1),
        _sched(id: 2, instructor: 2, room: 1, section: 1),
      ]);
      final types = result.map((c) => c.type).toSet();
      expect(types, {ConflictType.room, ConflictType.section});
    });

    test('MWF overlaps with M but not with TTH', () {
      final withM = ScheduleService.detectConflicts([
        _sched(id: 1, day: 'MWF'),
        _sched(id: 2, day: 'M'),
      ]);
      final withTth = ScheduleService.detectConflicts([
        _sched(id: 1, day: 'MWF'),
        _sched(id: 2, day: 'TTH'),
      ]);
      expect(withM, isNotEmpty);
      expect(withTth, isEmpty);
    });

    test('back-to-back classes are not a conflict', () {
      final result = ScheduleService.detectConflicts([
        _sched(id: 1, start: '08:00', end: '09:00'),
        _sched(id: 2, start: '09:00', end: '10:00'),
      ]);
      expect(result, isEmpty);
    });

    test('different semesters never conflict', () {
      final result = ScheduleService.detectConflicts([
        _sched(id: 1, semester: '1st Semester'),
        _sched(id: 2, semester: '2nd Semester'),
      ]);
      expect(result, isEmpty);
    });
  });
}
