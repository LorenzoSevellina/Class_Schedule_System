class ScheduleConstants {
  // Fixed department list used by the Subjects and Instructors dropdowns.
  // Add or rename departments here and both screens update automatically.
  static const departments = [
    'Computer Science',
    'Information Technology',
    'Information Systems',
    'Engineering',
    'Mathematics',
    'Science',
    'English',
    'Filipino',
    'Social Studies',
    'Physical Education',
    'Business',
    'General Education',
  ];

  static const semesters = [
    '1st Semester',
    '2nd Semester',
  ];

  // Subjects in this department can be taken by sections of ANY department.
  static const generalDepartment = 'General Education';

  // Departments a section can belong to (everything except General Education).
  static List<String> get sectionDepartments =>
      departments.where((d) => d != generalDepartment).toList();

  /// A subject may be scheduled for a section when it is a General Education
  /// subject, when the section has no department yet (older records), or when
  /// the subject and the section are in the same department.
  static bool sectionAcceptsSubject({
    required String? sectionDepartment,
    required String subjectDepartment,
  }) {
    if (subjectDepartment == generalDepartment) return true;
    if (sectionDepartment == null || sectionDepartment.isEmpty) return true;
    return sectionDepartment == subjectDepartment;
  }

  static const dayPatterns = [
    'Monday / Wednesday / Friday',
    'Tuesday / Thursday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  // Old short codes that were stored before full day names were used.
  static const legacyDays = {
    'MWF': 'Monday / Wednesday / Friday',
    'TTH': 'Tuesday / Thursday',
    'M': 'Monday',
    'T': 'Tuesday',
    'W': 'Wednesday',
    'TH': 'Thursday',
    'F': 'Friday',
    'S': 'Saturday',
  };

  /// Returns the full-name version of a stored day value (handles old codes).
  static String normalizeDay(String day) =>
      legacyDays[day.toUpperCase().trim()] ?? day;

  static const timeSlots = [
    {'label': '7:30 AM - 9:00 AM', 'start': '07:30', 'end': '09:00'},
    {'label': '8:00 AM - 9:00 AM', 'start': '08:00', 'end': '09:00'},
    {'label': '9:00 AM - 10:00 AM', 'start': '09:00', 'end': '10:00'},
    {'label': '9:00 AM - 10:30 AM', 'start': '09:00', 'end': '10:30'},
    {'label': '10:00 AM - 11:00 AM', 'start': '10:00', 'end': '11:00'},
    {'label': '10:30 AM - 12:00 PM', 'start': '10:30', 'end': '12:00'},
    {'label': '1:00 PM - 2:00 PM', 'start': '13:00', 'end': '14:00'},
    {'label': '1:00 PM - 2:30 PM', 'start': '13:00', 'end': '14:30'},
    {'label': '2:00 PM - 3:00 PM', 'start': '14:00', 'end': '15:00'},
    {'label': '2:30 PM - 4:00 PM', 'start': '14:30', 'end': '16:00'},
    {'label': '3:00 PM - 4:00 PM', 'start': '15:00', 'end': '16:00'},
    {'label': '4:00 PM - 5:30 PM', 'start': '16:00', 'end': '17:30'},
  ];

  static const schoolYears = [
    '2026-2027',
    '2027-2028',
    '2028-2029',
  ];

  static const roomStatuses = [
    'Available',
    'In Use',
    'Maintenance',
  ];
}
