import 'package:flutter/material.dart';
import '../constants/schedule_constants.dart';
import '../models/instructor_model.dart';
import '../models/room_model.dart';
import '../models/schedule_model.dart';
import '../models/section_model.dart';
import '../models/subject_model.dart';
import '../services/report_print_service.dart';
import '../services/resource_service.dart';
import '../services/schedule_service.dart';
import '../widgets/adaptive_data_table.dart';
import '../theme/responsive.dart';

enum ReportType { teacher, room, section, master }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  ReportType _reportType = ReportType.teacher;

  List<ScheduleModel> _allSchedules = [];
  List<SubjectModel> _subjects = [];
  List<InstructorModel> _instructors = [];
  List<RoomModel> _rooms = [];
  List<SectionModel> _sections = [];

  int? _selectedTeacherId;
  int? _selectedRoomId;
  int? _selectedSectionId;
  String _selectedSemester = 'All';
  String _selectedSchoolYear = 'All';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final schedules = await ScheduleService.instance.getSchedules();
    final subjects = await ResourceService.instance.getSubjects();
    final instructors = await ResourceService.instance.getInstructors();
    final rooms = await ResourceService.instance.getRooms();
    final sections = await ResourceService.instance.getSections();

    if (!mounted) return;
    setState(() {
      _allSchedules = schedules;
      _subjects = subjects;
      _instructors = instructors;
      _rooms = rooms;
      _sections = sections;

      if (_selectedTeacherId == null && _instructors.isNotEmpty) {
        _selectedTeacherId = _instructors.first.instructorId;
      }
      if (_selectedRoomId == null && _rooms.isNotEmpty) {
        _selectedRoomId = _rooms.first.roomId;
      }
      if (_selectedSectionId == null && _sections.isNotEmpty) {
        _selectedSectionId = _sections.first.sectionId;
      }
      _isLoading = false;
    });
  }

  String _format12Hour(String time24) {
    final parts = time24.split(':');
    if (parts.length != 2) return time24;
    int hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts[1];
    final period = hour >= 12 ? 'PM' : 'AM';
    if (hour == 0) {
      hour = 12;
    } else if (hour > 12) {
      hour -= 12;
    }
    return '$hour:$minute $period';
  }

  List<ScheduleModel> get _reportSchedules {
    return _allSchedules.where((s) {
      if (_selectedSemester != 'All' && s.semester != _selectedSemester) {
        return false;
      }
      if (_selectedSchoolYear != 'All' && s.schoolYear != _selectedSchoolYear) {
        return false;
      }
      switch (_reportType) {
        case ReportType.teacher:
          return _selectedTeacherId != null &&
              s.instructorId == _selectedTeacherId;
        case ReportType.room:
          return _selectedRoomId != null && s.roomId == _selectedRoomId;
        case ReportType.section:
          return _selectedSectionId != null &&
              s.sectionId == _selectedSectionId;
        case ReportType.master:
          return true;
      }
    }).toList();
  }

  String get _reportHeading {
    switch (_reportType) {
      case ReportType.teacher:
        final inst =
            _instructors.where((i) => i.instructorId == _selectedTeacherId);
        final name = inst.isNotEmpty ? inst.first.name : 'Selected Teacher';
        return 'Teacher Schedule Report: $name';
      case ReportType.room:
        final rm = _rooms.where((r) => r.roomId == _selectedRoomId);
        final name = rm.isNotEmpty ? rm.first.roomName : 'Selected Room';
        return 'Room Schedule Report: $name';
      case ReportType.section:
        final sec = _sections.where((s) => s.sectionId == _selectedSectionId);
        final name = sec.isNotEmpty
            ? '${sec.first.gradeLevel} - ${sec.first.sectionName}'
            : 'Selected Section';
        return 'Section Schedule Report: $name';
      case ReportType.master:
        return 'Master Class Schedule Report';
    }
  }

  String get _termSubtitle {
    final semText =
        _selectedSemester == 'All' ? 'All Semesters' : _selectedSemester;
    final syText = _selectedSchoolYear == 'All'
        ? 'All School Years'
        : 'SY $_selectedSchoolYear';
    return '$semText | $syText';
  }

  Future<void> _handlePrint() async {
    await ReportPrintService.printScheduleReport(
      reportTitle: _reportHeading,
      subtitle: _termSubtitle,
      schedules: _reportSchedules,
      subjects: _subjects,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final rows = _reportSchedules;
    final unitsByCode = {
      for (final sub in _subjects) sub.subjectCode: sub.units,
    };
    final int totalUnits = rows.fold<int>(
      0,
      (sum, s) => sum + (unitsByCode[s.subjectCode] ?? 0),
    );

    return SingleChildScrollView(
      padding: Responsive.pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 16,
            runSpacing: 12,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Schedule Reports & Printing',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF022249),
                    ),
                  ),
                  Text(
                    'Generate and print Teacher, Room, Section, or Master class schedules',
                  ),
                ],
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF022249),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
                onPressed: _handlePrint,
                icon: const Icon(Icons.print_rounded),
                label: const Text('Print / Export PDF'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ChoiceChip(
                label: const Text('Teacher Schedule Report'),
                selected: _reportType == ReportType.teacher,
                onSelected: (_) =>
                    setState(() => _reportType = ReportType.teacher),
              ),
              ChoiceChip(
                label: const Text('Room Schedule Report'),
                selected: _reportType == ReportType.room,
                onSelected: (_) =>
                    setState(() => _reportType = ReportType.room),
              ),
              ChoiceChip(
                label: const Text('Section Schedule Report'),
                selected: _reportType == ReportType.section,
                onSelected: (_) =>
                    setState(() => _reportType = ReportType.section),
              ),
              ChoiceChip(
                label: const Text('Master Schedule Report'),
                selected: _reportType == ReportType.master,
                onSelected: (_) =>
                    setState(() => _reportType = ReportType.master),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 16,
                runSpacing: 16,
                children: [
                  if (_reportType == ReportType.teacher)
                    SizedBox(
                      width: Responsive.fieldWidth(context, 280),
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: _selectedTeacherId,
                        decoration: const InputDecoration(
                          labelText: 'Select Teacher',
                          border: OutlineInputBorder(),
                        ),
                        items: _instructors
                            .map((i) => DropdownMenuItem(
                                  value: i.instructorId,
                                  child: Text(
                                    '#${i.instructorId} - ${i.name}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedTeacherId = v),
                      ),
                    ),
                  if (_reportType == ReportType.room)
                    SizedBox(
                      width: Responsive.fieldWidth(context, 280),
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: _selectedRoomId,
                        decoration: const InputDecoration(
                          labelText: 'Select Room',
                          border: OutlineInputBorder(),
                        ),
                        items: _rooms
                            .map((r) => DropdownMenuItem(
                                  value: r.roomId,
                                  child: Text(
                                    '${r.roomName} (${r.location})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedRoomId = v),
                      ),
                    ),
                  if (_reportType == ReportType.section)
                    SizedBox(
                      width: Responsive.fieldWidth(context, 280),
                      child: DropdownButtonFormField<int>(
                        isExpanded: true,
                        initialValue: _selectedSectionId,
                        decoration: const InputDecoration(
                          labelText: 'Select Grade Level / Section',
                          border: OutlineInputBorder(),
                        ),
                        items: _sections
                            .map((sec) => DropdownMenuItem(
                                  value: sec.sectionId,
                                  child: Text(
                                    '${sec.gradeLevel} - ${sec.sectionName}',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedSectionId = v),
                      ),
                    ),
                  SizedBox(
                    width: Responsive.fieldWidth(context, 200),
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _selectedSemester,
                      decoration: const InputDecoration(
                        labelText: 'Semester',
                        border: OutlineInputBorder(),
                      ),
                      items: ['All', ...ScheduleConstants.semesters]
                          .map((sem) =>
                              DropdownMenuItem(value: sem, child: Text(sem)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedSemester = v);
                      },
                    ),
                  ),
                  SizedBox(
                    width: Responsive.fieldWidth(context, 200),
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _selectedSchoolYear,
                      decoration: const InputDecoration(
                        labelText: 'School Year',
                        border: OutlineInputBorder(),
                      ),
                      items: ['All', ...ScheduleConstants.schoolYears]
                          .map((sy) =>
                              DropdownMenuItem(value: sy, child: Text(sy)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedSchoolYear = v);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            color: Colors.white,
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'OFFICIAL CLASS SCHEDULE REPORT',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFEA6A12),
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _reportHeading,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF022249),
                              ),
                            ),
                            Text(
                              _termSubtitle,
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Chip(label: Text('Total Classes: ${rows.length}')),
                          const SizedBox(height: 4),
                          Text(
                            'Total Credit Units: $totalUnits',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  if (rows.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          'No schedules found for this report selection.',
                        ),
                      ),
                    )
                  else
                    SingleChildScrollView(
                      
                      child: AdaptiveDataTable(
                        headingRowColor:
                            WidgetStateProperty.all(const Color(0xFFEEF2F8)),
                        columns: const [
                          DataColumn(label: Text('SUBJECT CODE')),
                          DataColumn(label: Text('SUBJECT NAME')),
                          DataColumn(label: Text('TEACHER NAME')),
                          DataColumn(label: Text('ROOM NUMBER')),
                          DataColumn(label: Text('GRADE LEVEL / SECTION')),
                          DataColumn(label: Text('DAY')),
                          DataColumn(label: Text('START TIME')),
                          DataColumn(label: Text('END TIME')),
                        ],
                        rows: rows.map((s) {
                          return DataRow(cells: [
                            DataCell(Text(
                              s.subjectCode,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            )),
                            DataCell(Text(s.subjectName ?? '-')),
                            DataCell(Text(s.instructorName ?? '-')),
                            DataCell(Text(s.roomName ?? '-')),
                            DataCell(Text(s.sectionName ?? '-')),
                            DataCell(Text(ScheduleConstants.normalizeDay(s.day))),
                            DataCell(Text(_format12Hour(s.startTime))),
                            DataCell(Text(_format12Hour(s.endTime))),
                          ]);
                        }).toList(),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
