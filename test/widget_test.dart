import 'package:flutter_test/flutter_test.dart';

import 'package:class_schedule_system/constants/schedule_constants.dart';
import 'package:class_schedule_system/main.dart';
import 'package:class_schedule_system/services/schedule_service.dart';

void main() {
  testWidgets('App opens on the login screen', (WidgetTester tester) async {
    await tester.pumpWidget(const ClassSchedulingApp());
    expect(find.text('Sign In'), findsOneWidget);
  });

  group('Day overlap', () {
    test('Monday / Wednesday / Friday overlaps with Monday', () {
      expect(
        ScheduleService.daysOverlap('Monday / Wednesday / Friday', 'Monday'),
        isTrue,
      );
    });

    test('Tuesday / Thursday does not overlap with Monday', () {
      expect(ScheduleService.daysOverlap('Tuesday / Thursday', 'Monday'),
          isFalse);
    });

    test('Thursday does not overlap with Tuesday', () {
      expect(ScheduleService.daysOverlap('Thursday', 'Tuesday'), isFalse);
    });

    test('old short codes still work', () {
      expect(ScheduleService.daysOverlap('MWF', 'M'), isTrue);
      expect(ScheduleService.daysOverlap('MWF', 'TTH'), isFalse);
      expect(ScheduleService.daysOverlap('MWF', 'Monday'), isTrue);
    });

    test('old short codes are shown as full names', () {
      expect(ScheduleConstants.normalizeDay('MWF'),
          'Monday / Wednesday / Friday');
      expect(ScheduleConstants.normalizeDay('TH'), 'Thursday');
      expect(ScheduleConstants.normalizeDay('Friday'), 'Friday');
    });
  });

  group('Time overlap', () {
    test('overlapping times clash', () {
      expect(ScheduleService.timesOverlap('08:00', '09:30', '09:00', '10:00'),
          isTrue);
    });

    test('back-to-back classes do not clash', () {
      expect(ScheduleService.timesOverlap('08:00', '09:00', '09:00', '10:00'),
          isFalse);
    });
  });

  group('Section department rule', () {
    test('same department is allowed', () {
      expect(
        ScheduleConstants.sectionAcceptsSubject(
          sectionDepartment: 'Computer Science',
          subjectDepartment: 'Computer Science',
        ),
        isTrue,
      );
    });

    test('different department is blocked', () {
      expect(
        ScheduleConstants.sectionAcceptsSubject(
          sectionDepartment: 'Information Technology',
          subjectDepartment: 'Computer Science',
        ),
        isFalse,
      );
    });

    test('General Education subjects fit any section', () {
      expect(
        ScheduleConstants.sectionAcceptsSubject(
          sectionDepartment: 'Information Technology',
          subjectDepartment: ScheduleConstants.generalDepartment,
        ),
        isTrue,
      );
    });

    test('sections without a department are not blocked', () {
      expect(
        ScheduleConstants.sectionAcceptsSubject(
          sectionDepartment: null,
          subjectDepartment: 'Mathematics',
        ),
        isTrue,
      );
    });
  });
}
