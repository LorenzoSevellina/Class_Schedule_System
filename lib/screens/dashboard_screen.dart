import 'package:flutter/material.dart';
import '../models/instructor_model.dart';
import '../models/room_model.dart';
import '../models/schedule_model.dart';
import '../models/section_model.dart';
import '../models/subject_model.dart';
import '../services/resource_service.dart';
import '../services/schedule_service.dart';
import '../widgets/adaptive_data_table.dart';
import '../theme/responsive.dart';
import '../constants/schedule_constants.dart';

class DashboardScreen extends StatefulWidget {
  final ValueChanged<int> onNavigate;

  const DashboardScreen({super.key, required this.onNavigate});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<ScheduleModel> _schedules = [];
  List<SubjectModel> _subjects = [];
  List<InstructorModel> _instructors = [];
  List<RoomModel> _rooms = [];
  List<SectionModel> _sections = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    final schedules = await ScheduleService.instance.getSchedules();
    final subjects = await ResourceService.instance.getSubjects();
    final instructors = await ResourceService.instance.getInstructors();
    final rooms = await ResourceService.instance.getRooms();
    final sections = await ResourceService.instance.getSections();

    if (!mounted) return;
    setState(() {
      _schedules = schedules;
      _subjects = subjects;
      _instructors = instructors;
      _rooms = rooms;
      _sections = sections;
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

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final availableRooms =
        _rooms.where((r) => r.status == 'Available').length;
    final inUseRooms = _rooms.where((r) => r.status == 'In Use').length;
    final maintenanceRooms =
        _rooms.where((r) => r.status == 'Maintenance').length;

    final firstSemCount =
        _schedules.where((s) => s.semester == '1st Semester').length;
    final secondSemCount =
        _schedules.where((s) => s.semester == '2nd Semester').length;

    final recentSchedules = _schedules.take(6).toList();
    final conflictCount = ScheduleService.detectConflicts(_schedules).length;

    return SingleChildScrollView(
      padding: Responsive.pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ==========Header
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Dashboard',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF022249),
                      ),
                    ),
                    Text(
                      'Real-time overview of class schedules, faculty, rooms, and sections',
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh Dashboard',
                onPressed: _loadDashboardData,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ============= Summary Cards
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: [
              _StatCard(
                title: 'Total Schedules',
                value: '${_schedules.length}',
                subtitle: '1st Sem: $firstSemCount | 2nd Sem: $secondSemCount',
                icon: Icons.calendar_today_rounded,
                accentColor: const Color(0xFFEA6A12),
                onTap: () => widget.onNavigate(1),
              ),
              _StatCard(
                title: 'Subjects',
                value: '${_subjects.length}',
                subtitle: 'Registered courses',
                icon: Icons.menu_book_rounded,
                accentColor: Colors.indigo,
                onTap: () => widget.onNavigate(3),
              ),
              _StatCard(
                title: 'Teachers',
                value: '${_instructors.length}',
                subtitle: 'Active faculty records',
                icon: Icons.people_alt_rounded,
                accentColor: Colors.blue.shade700,
                onTap: () => widget.onNavigate(4),
              ),
              _StatCard(
                title: 'Rooms',
                value: '${_rooms.length}',
                subtitle: '$availableRooms Available, $maintenanceRooms Maint.',
                icon: Icons.meeting_room_rounded,
                accentColor: Colors.amber.shade800,
                onTap: () => widget.onNavigate(2),
              ),
              _StatCard(
                title: 'Sections',
                value: '${_sections.length}',
                subtitle: 'Grade levels & classes',
                icon: Icons.class_rounded,
                accentColor: Colors.purple.shade700,
                onTap: () => widget.onNavigate(5),
              ),
              _StatCard(
                title: 'Conflicts',
                value: '$conflictCount',
                subtitle: conflictCount == 0
                    ? 'No clashes detected'
                    : 'Teacher / room / section clashes',
                icon: Icons.warning_amber_rounded,
                accentColor:
                    conflictCount == 0 ? Colors.green.shade700 : Colors.red.shade700,
                onTap: () => widget.onNavigate(7),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // ==============Quick action
          const Text(
            'Quick Actions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF022249),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEA6A12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                ),
                onPressed: () => widget.onNavigate(1),
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Create Class Schedule'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onNavigate(3),
                icon: const Icon(Icons.menu_book_outlined),
                label: const Text('Manage Subjects'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onNavigate(4),
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Manage Teachers'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onNavigate(2),
                icon: const Icon(Icons.meeting_room_outlined),
                label: const Text('Manage Rooms'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onNavigate(5),
                icon: const Icon(Icons.class_outlined),
                label: const Text('Manage Sections'),
              ),
              OutlinedButton.icon(
                onPressed: () => widget.onNavigate(6),
                icon: const Icon(Icons.print_outlined),
                label: const Text('Schedule Reports'),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // ============ Availability for room
          Card(
            color: Colors.white,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Room Status Overview',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF022249),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 16,
                    runSpacing: 10,
                    children: [
                      _StatusPill(
                        label: 'Available',
                        count: availableRooms,
                        color: Colors.green,
                      ),
                      _StatusPill(
                        label: 'In Use',
                        count: inUseRooms,
                        color: Colors.amber.shade800,
                      ),
                      _StatusPill(
                        label: 'Maintenance',
                        count: maintenanceRooms,
                        color: Colors.grey.shade700,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 28),

          // ========Schedule preview
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Scheduled Classes Overview',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF022249),
                  ),
                ),
              ),
              TextButton(
                onPressed: () => widget.onNavigate(1),
                child: const Text('View All Schedules ->'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Card(
            color: Colors.white,
            child: recentSchedules.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No schedules created yet. Click "Create Class Schedule" above to get started.',
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    
                    child: AdaptiveDataTable(
                      columns: const [
                        DataColumn(label: Text('SUBJECT')),
                        DataColumn(label: Text('TEACHER')),
                        DataColumn(label: Text('ROOM')),
                        DataColumn(label: Text('GRADE / SECTION')),
                        DataColumn(label: Text('DAY')),
                        DataColumn(label: Text('TIME')),
                        DataColumn(label: Text('SEMESTER')),
                      ],
                      rows: recentSchedules.map((sched) {
                        return DataRow(cells: [
                          DataCell(Text(
                            '${sched.subjectCode} - ${sched.subjectName ?? ''}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          )),
                          DataCell(Text(sched.instructorName ?? '-')),
                          DataCell(Text(sched.roomName ?? '-')),
                          DataCell(Text(sched.sectionName ?? '-')),
                          DataCell(Text(ScheduleConstants.normalizeDay(sched.day))),
                          DataCell(Text(
                            '${_format12Hour(sched.startTime)} - ${_format12Hour(sched.endTime)}',
                          )),
                          DataCell(Text(sched.semester)),
                        ]);
                      }).toList(),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  const _StatCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: Responsive.isPhone(context)
          ? (Responsive.width(context) - 28 - 12) / 2
          : 220,
      child: Card(
        color: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(icon, color: accentColor, size: 22),
                    ),
                    const Spacer(),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF022249),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Color(0xFF022249),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _StatusPill({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 5, backgroundColor: color),
          const SizedBox(width: 8),
          Text(
            '$label: $count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
