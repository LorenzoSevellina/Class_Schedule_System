import 'package:flutter/material.dart';
import '../constants/schedule_constants.dart';
import '../models/schedule_model.dart';
import '../services/schedule_service.dart';
import '../theme/responsive.dart';

class ConflictsScreen extends StatefulWidget {
  final ValueChanged<int>? onNavigate;

  const ConflictsScreen({super.key, this.onNavigate});

  @override
  State<ConflictsScreen> createState() => _ConflictsScreenState();
}

class _ConflictsScreenState extends State<ConflictsScreen> {
  List<ScheduleConflict> _conflicts = [];
  bool _isLoading = true;
  String _semester = 'All';
  String _schoolYear = 'All';
  ConflictType? _typeFilter;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final conflicts = await ScheduleService.instance.getAllConflicts(
      semester: _semester,
      schoolYear: _schoolYear,
    );
    if (!mounted) return;
    setState(() {
      _conflicts = conflicts;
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

  Color _colorFor(ConflictType t) {
    switch (t) {
      case ConflictType.teacher:
        return Colors.red.shade700;
      case ConflictType.room:
        return Colors.orange.shade800;
      case ConflictType.section:
        return Colors.purple.shade700;
    }
  }

  IconData _iconFor(ConflictType t) {
    switch (t) {
      case ConflictType.teacher:
        return Icons.person_off_outlined;
      case ConflictType.room:
        return Icons.meeting_room_outlined;
      case ConflictType.section:
        return Icons.groups_outlined;
    }
  }

  int _count(ConflictType t) => _conflicts.where((c) => c.type == t).length;

  Widget _scheduleLine(ScheduleModel s) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        '${s.subjectCode} - ${s.subjectName ?? ''}  |  ${s.instructorName ?? '-'}  |  '
        '${s.roomName ?? '-'}  |  ${s.sectionName ?? '-'}  |  '
        '${ScheduleConstants.normalizeDay(s.day)} ${_format12Hour(s.startTime)} - ${_format12Hour(s.endTime)}',
        style: const TextStyle(fontSize: 13),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _typeFilter == null
        ? _conflicts
        : _conflicts.where((c) => c.type == _typeFilter).toList();

    return Padding(
      padding: Responsive.pagePadding(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Schedule Conflicts',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF022249),
                      ),
                    ),
                    Text(
                        'Teacher, room, and section clashes found in the saved schedules'),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Re-scan',
                onPressed: _load,
                icon: const Icon(Icons.refresh),
              ),
              if (widget.onNavigate != null)
                OutlinedButton.icon(
                  onPressed: () => widget.onNavigate!(1),
                  icon: const Icon(Icons.calendar_today_outlined),
                  label: const Text('Go to Schedules'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: Responsive.fieldWidth(context, 200),
                child: DropdownButtonFormField<String>(
                  initialValue: _semester,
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
                    if (v == null) return;
                    setState(() => _semester = v);
                    _load();
                  },
                ),
              ),
              SizedBox(
                width: Responsive.fieldWidth(context, 200),
                child: DropdownButtonFormField<String>(
                  initialValue: _schoolYear,
                  decoration: const InputDecoration(
                    labelText: 'School Year',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: ['All', ...ScheduleConstants.schoolYears]
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _schoolYear = v);
                    _load();
                  },
                ),
              ),
              ChoiceChip(
                label: Text('All (${_conflicts.length})'),
                selected: _typeFilter == null,
                onSelected: (_) => setState(() => _typeFilter = null),
              ),
              for (final t in ConflictType.values)
                ChoiceChip(
                  avatar: Icon(_iconFor(t), size: 16, color: _colorFor(t)),
                  label: Text(
                      '${t.name[0].toUpperCase()}${t.name.substring(1)} (${_count(t)})'),
                  selected: _typeFilter == t,
                  onSelected: (_) => setState(() => _typeFilter = t),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : visible.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_outline,
                                size: 56, color: Colors.green.shade600),
                            const SizedBox(height: 8),
                            const Text('No conflicts found.',
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                      )
                    : ListView.separated(
                        itemCount: visible.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final c = visible[i];
                          final color = _colorFor(c.type);
                          return Card(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: color.withValues(alpha: 0.4)),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(_iconFor(c.type), color: color),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${c.label}: ${c.resourceName}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: color,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '${c.first.semester} (${c.first.schoolYear})',
                                        style: const TextStyle(
                                            fontSize: 12, color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  _scheduleLine(c.first),
                                  _scheduleLine(c.second),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
