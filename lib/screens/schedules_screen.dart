import 'package:flutter/material.dart';
import '../constants/schedule_constants.dart';
import '../models/instructor_model.dart';
import '../models/room_model.dart';
import '../models/schedule_model.dart';
import '../models/section_model.dart';
import '../models/subject_model.dart';
import '../services/resource_service.dart';
import '../services/schedule_service.dart';
import '../widgets/adaptive_data_table.dart';
import '../theme/responsive.dart';

class SchedulesScreen extends StatefulWidget {
  const SchedulesScreen({super.key});

  @override
  State<SchedulesScreen> createState() => _SchedulesScreenState();
}

class _SchedulesScreenState extends State<SchedulesScreen> {
  List<SubjectModel> _subjects = [];
  List<InstructorModel> _instructors = [];
  List<RoomModel> _rooms = [];
  List<SectionModel> _sections = [];
  List<ScheduleModel> _schedules = [];

 
  int? _editingScheduleId;

  
  String? _selectedSubjectCode;
  int? _selectedInstructorId;
  int? _selectedRoomId;
  int? _selectedSectionId;
  String _selectedDay = ScheduleConstants.dayPatterns.first;
  int _selectedTimeSlotIndex = 0;
  String _selectedSemester = ScheduleConstants.semesters.first;
  String _selectedSchoolYear = ScheduleConstants.schoolYears.first;

  // Search w/ filters
  String _searchQuery = '';
  int? _filterTeacherId;
  int? _filterRoomId;
  String? _filterSubjectCode;
  int? _filterSectionId;
  String _filterSemester = 'All';

  List<String> _conflictAlerts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    final subjects = await ResourceService.instance.getSubjects();
    final instructors = await ResourceService.instance.getInstructors();
    final rooms = await ResourceService.instance.getRooms();
    final sections = await ResourceService.instance.getSections();
    final schedules = await ScheduleService.instance.getSchedules();

    if (!mounted) return;
    setState(() {
      _subjects = subjects;
      _instructors = instructors;
      _rooms = rooms;
      _sections = sections;
      _schedules = schedules;

      if (_selectedSubjectCode == null && _subjects.isNotEmpty) {
        _selectedSubjectCode = _subjects.first.subjectCode;
      }
      _syncQualifiedInstructor();

      if (_selectedRoomId == null && _rooms.isNotEmpty) {
        _selectedRoomId = _rooms.first.roomId;
      }
      _syncEligibleSection();
      _isLoading = false;
    });
  }

  List<InstructorModel> get _qualifiedInstructors {
    if (_selectedSubjectCode == null) return _instructors;
    return _instructors
        .where((inst) =>
            inst.teachableSubjectCodes.contains(_selectedSubjectCode))
        .toList();
  }

  /// Sections that can take the selected subject: same department, or any
  /// section when the subject is General Education.
  List<SectionModel> get _eligibleSections {
    if (_selectedSubjectCode == null) return _sections;
    final match = _subjects.where((s) => s.subjectCode == _selectedSubjectCode);
    if (match.isEmpty) return _sections;
    final dept = match.first.department;
    return _sections
        .where((sec) => ScheduleConstants.sectionAcceptsSubject(
              sectionDepartment: sec.department,
              subjectDepartment: dept,
            ))
        .toList();
  }

  void _syncEligibleSection() {
    final eligible = _eligibleSections;
    if (eligible.isEmpty) {
      _selectedSectionId = null;
    } else if (!eligible.any((s) => s.sectionId == _selectedSectionId)) {
      _selectedSectionId = eligible.first.sectionId;
    }
  }

  void _syncQualifiedInstructor() {
    final qualified = _qualifiedInstructors;
    if (qualified.isEmpty) {
      _selectedInstructorId = null;
    } else if (!qualified.any((i) => i.instructorId == _selectedInstructorId)) {
      _selectedInstructorId = qualified.first.instructorId;
    }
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

  void _startEditing(ScheduleModel sched) {
    final slotIndex = ScheduleConstants.timeSlots.indexWhere(
      (slot) =>
          slot['start'] == sched.startTime && slot['end'] == sched.endTime,
    );

    setState(() {
      _editingScheduleId = sched.scheduleId;
      _selectedSubjectCode = _subjects.any((s) => s.subjectCode == sched.subjectCode)
          ? sched.subjectCode
          : (_subjects.isNotEmpty ? _subjects.first.subjectCode : null);

      final qualified = _qualifiedInstructors;
      _selectedInstructorId = qualified.any((i) => i.instructorId == sched.instructorId)
          ? sched.instructorId
          : (qualified.isNotEmpty ? qualified.first.instructorId : null);

      _selectedRoomId = _rooms.any((r) => r.roomId == sched.roomId)
          ? sched.roomId
          : (_rooms.isNotEmpty ? _rooms.first.roomId : null);

      _selectedSectionId =
          _eligibleSections.any((sec) => sec.sectionId == sched.sectionId)
              ? sched.sectionId
              : (_eligibleSections.isNotEmpty
                  ? _eligibleSections.first.sectionId
                  : null);

      final editDay = ScheduleConstants.normalizeDay(sched.day);
      _selectedDay = ScheduleConstants.dayPatterns.contains(editDay)
          ? editDay
          : ScheduleConstants.dayPatterns.first;
      _selectedTimeSlotIndex = slotIndex >= 0 ? slotIndex : 0;
      _selectedSemester = ScheduleConstants.semesters.contains(sched.semester)
          ? sched.semester
          : ScheduleConstants.semesters.first;
      _selectedSchoolYear =
          ScheduleConstants.schoolYears.contains(sched.schoolYear)
              ? sched.schoolYear
              : ScheduleConstants.schoolYears.first;
      _conflictAlerts = [];
    });
  }

  void _cancelEditing() {
    setState(() {
      _editingScheduleId = null;
      _conflictAlerts = [];
    });
  }

  Future<void> _validateAndSave() async {
    if (_selectedSubjectCode == null ||
        _selectedInstructorId == null ||
        _selectedRoomId == null ||
        _selectedSectionId == null) {
      setState(() {
        _conflictAlerts = [
          'Please select a Subject, a qualified Teacher, a Room, and a Section before saving.',
        ];
      });
      return;
    }

    final slot = ScheduleConstants.timeSlots[_selectedTimeSlotIndex];
    final candidate = ScheduleModel(
      scheduleId: _editingScheduleId,
      subjectCode: _selectedSubjectCode!,
      instructorId: _selectedInstructorId!,
      roomId: _selectedRoomId!,
      sectionId: _selectedSectionId!,
      day: _selectedDay,
      startTime: slot['start']!,
      endTime: slot['end']!,
      semester: _selectedSemester,
      schoolYear: _selectedSchoolYear,
    );

    final conflicts = await ScheduleService.instance.validateSchedule(
      candidate,
      ignoreScheduleId: _editingScheduleId,
    );

    if (!mounted) return;

    if (conflicts.isNotEmpty) {
      setState(() => _conflictAlerts = conflicts);
      return;
    }

    final wasEditing = _editingScheduleId != null;
    if (wasEditing) {
      await ScheduleService.instance.updateSchedule(candidate);
    } else {
      await ScheduleService.instance.insertSchedule(candidate);
    }

    if (!mounted) return;

    setState(() {
      _editingScheduleId = null;
      _conflictAlerts = [];
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          wasEditing
              ? 'Schedule updated successfully!'
              : 'Schedule validated and saved successfully!',
        ),
        backgroundColor: Colors.green,
      ),
    );
    _loadAllData();
  }

  void _resetFilters() {
    setState(() {
      _searchQuery = '';
      _filterTeacherId = null;
      _filterRoomId = null;
      _filterSubjectCode = null;
      _filterSectionId = null;
      _filterSemester = 'All';
    });
  }

  List<ScheduleModel> get _filteredSchedules {
    return _schedules.where((s) {
      if (_filterSemester != 'All' && s.semester != _filterSemester) {
        return false;
      }
      if (_filterTeacherId != null && s.instructorId != _filterTeacherId) {
        return false;
      }
      if (_filterRoomId != null && s.roomId != _filterRoomId) {
        return false;
      }
      if (_filterSubjectCode != null && s.subjectCode != _filterSubjectCode) {
        return false;
      }
      if (_filterSectionId != null && s.sectionId != _filterSectionId) {
        return false;
      }

      final q = _searchQuery.toLowerCase().trim();
      if (q.isEmpty) return true;

      return s.subjectCode.toLowerCase().contains(q) ||
          (s.subjectName ?? '').toLowerCase().contains(q) ||
          (s.instructorName ?? '').toLowerCase().contains(q) ||
          (s.roomName ?? '').toLowerCase().contains(q) ||
          (s.sectionName ?? '').toLowerCase().contains(q) ||
          ScheduleConstants.normalizeDay(s.day).toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final qualifiedInstructors = _qualifiedInstructors;
    final isEditing = _editingScheduleId != null;

    return SingleChildScrollView(
      padding: Responsive.pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isEditing
                ? 'Edit Class Schedule (#$_editingScheduleId)'
                : 'Create Class Schedule',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Color(0xFF022249),
            ),
          ),
          const Text(
            'Assign subjects, teachers, rooms, sections, days, and time blocks. Teacher, room, and section conflicts are detected automatically.',
          ),
          const SizedBox(height: 20),

          // Schedule maker card
          Card(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: isEditing
                  ? const BorderSide(color: Colors.blue, width: 1.5)
                  : BorderSide.none,
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      // Dropdown for subjects
                      SizedBox(
                        width: Responsive.fieldWidth(context, 280),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedSubjectCode,
                          decoration: const InputDecoration(
                            labelText: 'SUBJECT',
                            border: OutlineInputBorder(),
                          ),
                          items: _subjects
                              .map((s) => DropdownMenuItem(
                                    value: s.subjectCode,
                                    child: Text(
                                      '${s.subjectCode} - ${s.subjectName}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedSubjectCode = val;
                              _syncQualifiedInstructor();
                              _syncEligibleSection();
                              _conflictAlerts = [];
                            });
                          },
                        ),
                      ),

                      //Teacher dropdown
                      SizedBox(
                        width: Responsive.fieldWidth(context, 280),
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          initialValue: _selectedInstructorId,
                          decoration: InputDecoration(
                            labelText: 'TEACHER (Qualified)',
                            border: const OutlineInputBorder(),
                            helperText: qualifiedInstructors.isEmpty
                                ? 'No teacher assigned to this subject yet'
                                : null,
                            helperStyle: const TextStyle(color: Colors.red),
                          ),
                          items: qualifiedInstructors
                              .map((i) => DropdownMenuItem(
                                    value: i.instructorId,
                                    child: Text(
                                      '#${i.instructorId} - ${i.name}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedInstructorId = val;
                              _conflictAlerts = [];
                            });
                          },
                        ),
                      ),

                      //Room dropdown
                      SizedBox(
                        width: Responsive.fieldWidth(context, 240),
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          initialValue: _selectedRoomId,
                          decoration: const InputDecoration(
                            labelText: 'ROOM',
                            border: OutlineInputBorder(),
                          ),
                          items: _rooms
                              .map((r) => DropdownMenuItem(
                                    value: r.roomId,
                                    child: Text(
                                      '${r.roomName} (${r.status})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedRoomId = val;
                              _conflictAlerts = [];
                            });
                          },
                        ),
                      ),

                      // Grade & section dropdown
                      SizedBox(
                        width: Responsive.fieldWidth(context, 250),
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          initialValue: _selectedSectionId,
                          decoration: InputDecoration(
                            labelText: 'GRADE LEVEL / SECTION',
                            border: const OutlineInputBorder(),
                            helperText: _eligibleSections.isEmpty
                                ? 'No section matches this subject\'s department'
                                : null,
                            helperStyle: const TextStyle(color: Colors.red),
                          ),
                          items: _eligibleSections
                              .map((sec) => DropdownMenuItem(
                                    value: sec.sectionId,
                                    child: Text(
                                      '${sec.gradeLevel} - ${sec.sectionName}',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            setState(() {
                              _selectedSectionId = val;
                              _conflictAlerts = [];
                            });
                          },
                        ),
                      ),

                      //day dropdown
                      SizedBox(
                        width: Responsive.fieldWidth(context, 280),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedDay,
                          decoration: const InputDecoration(
                            labelText: 'DAY',
                            border: OutlineInputBorder(),
                          ),
                          items: ScheduleConstants.dayPatterns
                              .map((d) =>
                                  DropdownMenuItem(value: d, child: Text(d)))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedDay = val;
                                _conflictAlerts = [];
                              });
                            }
                          },
                        ),
                      ),

                      // Fixed time slot dropdown
                      SizedBox(
                        width: Responsive.fieldWidth(context, 240),
                        child: DropdownButtonFormField<int>(
                          isExpanded: true,
                          initialValue: _selectedTimeSlotIndex,
                          decoration: const InputDecoration(
                            labelText: 'TIME (Start - End)',
                            border: OutlineInputBorder(),
                          ),
                          items: List.generate(
                            ScheduleConstants.timeSlots.length,
                            (index) => DropdownMenuItem<int>(
                              value: index,
                              child: Text(
                                ScheduleConstants.timeSlots[index]['label']!,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedTimeSlotIndex = val;
                                _conflictAlerts = [];
                              });
                            }
                          },
                        ),
                      ),

                      //Semester dropdown
                      SizedBox(
                        width: Responsive.fieldWidth(context, 200),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedSemester,
                          decoration: const InputDecoration(
                            labelText: 'SEMESTER',
                            border: OutlineInputBorder(),
                          ),
                          items: ScheduleConstants.semesters
                              .map((sem) => DropdownMenuItem(
                                    value: sem,
                                    child: Text(sem),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedSemester = val;
                                _conflictAlerts = [];
                              });
                            }
                          },
                        ),
                      ),

                      // School year dropdown
                      SizedBox(
                        width: Responsive.fieldWidth(context, 180),
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: _selectedSchoolYear,
                          decoration: const InputDecoration(
                            labelText: 'SCHOOL YEAR',
                            border: OutlineInputBorder(),
                          ),
                          items: ScheduleConstants.schoolYears
                              .map((sy) =>
                                  DropdownMenuItem(value: sy, child: Text(sy)))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _selectedSchoolYear = val;
                                _conflictAlerts = [];
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  //action button
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: isEditing
                              ? Colors.blue.shade700
                              : const Color(0xFFEA6A12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 14,
                          ),
                        ),
                        onPressed: _validateAndSave,
                        icon: Icon(isEditing
                            ? Icons.save_outlined
                            : Icons.check_circle_outline),
                        label: Text(isEditing
                            ? 'Update Schedule'
                            : 'Validate & Save Schedule'),
                      ),
                      if (isEditing)
                        OutlinedButton.icon(
                          onPressed: _cancelEditing,
                          icon: const Icon(Icons.close),
                          label: const Text('Cancel Edit'),
                        ),
                      if (_conflictAlerts.isNotEmpty)
                        OutlinedButton(
                          onPressed: () =>
                              setState(() => _conflictAlerts = []),
                          child: const Text('Clear Alerts'),
                        ),
                    ],
                  ),

                  // conflict banner
                  if (_conflictAlerts.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.shade300),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.warning_amber_rounded,
                                  color: Colors.red.shade800),
                              const SizedBox(width: 8),
                              Text(
                                'CONFLICT DETECTED',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red.shade900,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ..._conflictAlerts.map(
                            (msg) => Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: Text(
                                '• $msg',
                                style: TextStyle(color: Colors.red.shade900),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 28),

        //======== Search and filter
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Existing Schedules',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF022249),
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _resetFilters,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reset Filters'),
              ),
            ],
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              //Search box
              SizedBox(
                width: Responsive.fieldWidth(context, 280),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search schedules...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  onChanged: (v) => setState(() => _searchQuery = v),
                ),
              ),

              //Filter by teacher
              SizedBox(
                width: Responsive.fieldWidth(context, 210),
                child: DropdownButtonFormField<int?>(
                  isExpanded: true,
                  initialValue: _filterTeacherId,
                  decoration: const InputDecoration(
                    labelText: 'Filter by Teacher',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All Teachers'),
                    ),
                    ..._instructors.map((i) => DropdownMenuItem<int?>(
                          value: i.instructorId,
                          child: Text(i.name, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) => setState(() => _filterTeacherId = v),
                ),
              ),

              //Filter by room
              SizedBox(
                width: Responsive.fieldWidth(context, 190),
                child: DropdownButtonFormField<int?>(
                  isExpanded: true,
                  initialValue: _filterRoomId,
                  decoration: const InputDecoration(
                    labelText: 'Filter by Room',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All Rooms'),
                    ),
                    ..._rooms.map((r) => DropdownMenuItem<int?>(
                          value: r.roomId,
                          child: Text(r.roomName, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) => setState(() => _filterRoomId = v),
                ),
              ),

              //Filter by subject
              SizedBox(
                width: Responsive.fieldWidth(context, 210),
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _filterSubjectCode,
                  decoration: const InputDecoration(
                    labelText: 'Filter by Subject',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All Subjects'),
                    ),
                    ..._subjects.map((s) => DropdownMenuItem<String?>(
                          value: s.subjectCode,
                          child: Text(
                            '${s.subjectCode} - ${s.subjectName}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        )),
                  ],
                  onChanged: (v) => setState(() => _filterSubjectCode = v),
                ),
              ),

              //Filter by section
              SizedBox(
                width: Responsive.fieldWidth(context, 210),
                child: DropdownButtonFormField<int?>(
                  isExpanded: true,
                  initialValue: _filterSectionId,
                  decoration: const InputDecoration(
                    labelText: 'Filter by Section',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('All Sections'),
                    ),
                    ..._sections.map((sec) => DropdownMenuItem<int?>(
                          value: sec.sectionId,
                          child: Text(
                            '${sec.gradeLevel} - ${sec.sectionName}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        )),
                  ],
                  onChanged: (v) => setState(() => _filterSectionId = v),
                ),
              ),

              //filter by semester
              SizedBox(
                width: Responsive.fieldWidth(context, 180),
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: _filterSemester,
                  decoration: const InputDecoration(
                    labelText: 'Semester',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: ['All', ...ScheduleConstants.semesters]
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _filterSemester = v);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          //=========== Schedule Data Table
          Card(
            child: _filteredSchedules.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text('No matching schedules found.'),
                    ),
                  )
                : SingleChildScrollView(
                    
                    child: AdaptiveDataTable(
                      columns: const [
                        DataColumn(label: Text('SUBJECT CODE')),
                        DataColumn(label: Text('SUBJECT NAME')),
                        DataColumn(label: Text('TEACHER NAME')),
                        DataColumn(label: Text('ROOM NUMBER')),
                        DataColumn(label: Text('GRADE LEVEL / SECTION')),
                        DataColumn(label: Text('DAY')),
                        DataColumn(label: Text('START TIME')),
                        DataColumn(label: Text('END TIME')),
                        DataColumn(label: Text('TERM')),
                        DataColumn(label: Text('ACTIONS')),
                      ],
                      rows: _filteredSchedules.map((sched) {
                        return DataRow(
                          selected: sched.scheduleId == _editingScheduleId,
                          cells: [
                            DataCell(Text(
                              sched.subjectCode,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            )),
                            DataCell(Text(sched.subjectName ?? '-')),
                            DataCell(Text(sched.instructorName ?? '-')),
                            DataCell(Text(sched.roomName ?? '-')),
                            DataCell(Text(sched.sectionName ?? '-')),
                            DataCell(Text(ScheduleConstants.normalizeDay(sched.day))),
                            DataCell(Text(_format12Hour(sched.startTime))),
                            DataCell(Text(_format12Hour(sched.endTime))),
                            DataCell(Text(
                                '${sched.semester} (${sched.schoolYear})')),
                            DataCell(Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Edit Schedule',
                                  icon: const Icon(Icons.edit_outlined,
                                      color: Colors.blue),
                                  onPressed: () => _startEditing(sched),
                                ),
                                IconButton(
                                  tooltip: 'Delete Schedule',
                                  icon: const Icon(Icons.delete_outline,
                                      color: Colors.red),
                                  onPressed: () async {
                                    if (sched.scheduleId != null) {
                                      await ScheduleService.instance
                                          .deleteSchedule(sched.scheduleId!);
                                      if (_editingScheduleId ==
                                          sched.scheduleId) {
                                        _cancelEditing();
                                      }
                                      _loadAllData();
                                    }
                                  },
                                ),
                              ],
                            )),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
