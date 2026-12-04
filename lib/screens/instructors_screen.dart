import 'package:flutter/material.dart';
import '../constants/schedule_constants.dart';
import '../models/instructor_model.dart';
import '../models/subject_model.dart';
import '../services/resource_service.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/adaptive_data_table.dart';
import '../theme/responsive.dart';

class InstructorsScreen extends StatefulWidget {
  const InstructorsScreen({super.key});

  @override
  State<InstructorsScreen> createState() => _InstructorsScreenState();
}

class _InstructorsScreenState extends State<InstructorsScreen> {
  List<InstructorModel> _instructors = [];
  List<SubjectModel> _availableSubjects = [];
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final instructors = await ResourceService.instance.getInstructors();
    final subjects = await ResourceService.instance.getSubjects();
    if (!mounted) return;
    setState(() {
      _instructors = instructors;
      _availableSubjects = subjects;
      _isLoading = false;
    });
  }

  List<InstructorModel> get _filteredInstructors {
    return _instructors.where((i) {
      return i.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          i.department.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          i.teachableSubjectCodes.any(
              (c) => c.toLowerCase().contains(_searchQuery.toLowerCase()));
    }).toList();
  }

  void _openInstructorDialog({InstructorModel? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    String? selectedDepartment = existing?.department;
    final availCtrl = TextEditingController(
        text: existing?.availability ?? 'Mon, Wed, Fri 8:00 AM - 4:00 PM');
    final selectedCodes =
        Set<String>.from(existing?.teachableSubjectCodes ?? []);
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit
              ? 'Edit Instructor (ID: ${existing.instructorId})'
              : 'Add Instructor'),
          content: SizedBox(
            width: 460,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Instructor Full Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedDepartment,
                      decoration: const InputDecoration(
                        labelText: 'Department',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        ...ScheduleConstants.departments,
                        // keep a legacy value so old records can still be edited
                        if (selectedDepartment != null &&
                            !ScheduleConstants.departments
                                .contains(selectedDepartment))
                          selectedDepartment!,
                      ]
                          .map((d) =>
                              DropdownMenuItem(value: d, child: Text(d)))
                          .toList(),
                      onChanged: (val) {
                        setDialogState(() {
                          selectedDepartment = val;
                          // a teacher can only teach subjects of their own department
                          selectedCodes.removeWhere((code) => !_availableSubjects
                              .any((s) =>
                                  s.subjectCode == code &&
                                  s.department == val));
                        });
                      },
                      validator: (v) => v == null ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: availCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Preferred Availability',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      selectedDepartment == null
                          ? 'Subjects Qualified to Teach:'
                          : 'Subjects Qualified to Teach ($selectedDepartment):',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    if (selectedDepartment == null)
                      Text(
                        'Select a department first to see its subjects.',
                        style: TextStyle(
                            color: Colors.orange.shade800, fontSize: 13),
                      )
                    else if (_availableSubjects
                        .where((s) => s.department == selectedDepartment)
                        .isEmpty)
                      Text(
                        'No subjects under $selectedDepartment yet. Add them first in the Subjects tab.',
                        style: TextStyle(
                            color: Colors.orange.shade800, fontSize: 13),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _availableSubjects
                            .where((s) => s.department == selectedDepartment)
                            .map((subj) {
                          final isSelected =
                              selectedCodes.contains(subj.subjectCode);
                          return FilterChip(
                            label: Text(
                                '${subj.subjectCode} - ${subj.subjectName}'),
                            selected: isSelected,
                            onSelected: (checked) {
                              setDialogState(() {
                                if (checked) {
                                  selectedCodes.add(subj.subjectCode);
                                } else {
                                  selectedCodes.remove(subj.subjectCode);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final instructor = InstructorModel(
                  instructorId: existing?.instructorId,
                  name: nameCtrl.text.trim(),
                  department: selectedDepartment!,
                  availability: availCtrl.text.trim(),
                  teachableSubjectCodes: (selectedCodes
                          .where((code) => _availableSubjects.any((s) =>
                              s.subjectCode == code &&
                              s.department == selectedDepartment))
                          .toList()
                        ..sort()),
                );
                try {
                  if (isEdit) {
                    await ResourceService.instance.updateInstructor(instructor);
                  } else {
                    await ResourceService.instance.insertInstructor(instructor);
                  }
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  _loadData();
                } catch (e) {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error saving instructor: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                      'Instructor Management',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF022249),
                      ),
                    ),
                    Text(
                        'Manage instructors, IDs, availability, and subjects they can teach'),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF022249),
                ),
                onPressed: () => _openInstructorDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add Instructor'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search instructors by name, department, or subject...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (v) => setState(() => _searchQuery = v),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredInstructors.isEmpty
                    ? const Center(
                        child: Text(
                            'No instructors found. Click "+ Add Instructor".'),
                      )
                    : Card(
                        child: SingleChildScrollView(
                          
                          child: SingleChildScrollView(
                            child: AdaptiveDataTable(
                              dataRowMaxHeight: 64,
                              columns: const [
                                DataColumn(label: Text('ID')),
                                DataColumn(label: Text('INSTRUCTOR')),
                                DataColumn(label: Text('DEPARTMENT')),
                                DataColumn(label: Text('CAN TEACH')),
                                DataColumn(label: Text('AVAILABILITY')),
                                DataColumn(label: Text('ACTIONS')),
                              ],
                              rows: _filteredInstructors.map((inst) {
                                return DataRow(cells: [
                                  DataCell(Text('#${inst.instructorId}')),
                                  DataCell(Text(
                                    inst.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  )),
                                  DataCell(Text(inst.department)),
                                  DataCell(
                                    inst.teachableSubjectCodes.isEmpty
                                        ? const Text('None assigned',
                                            style:
                                                TextStyle(color: Colors.grey))
                                        : Wrap(
                                            spacing: 4,
                                            children: inst.teachableSubjectCodes
                                                .map((code) => Chip(
                                                      label: Text(
                                                        code,
                                                        style: const TextStyle(
                                                            fontSize: 11),
                                                      ),
                                                      visualDensity:
                                                          VisualDensity.compact,
                                                    ))
                                                .toList(),
                                          ),
                                  ),
                                  DataCell(Text(inst.availability ?? '-')),
                                  DataCell(Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined,
                                            color: Colors.blue),
                                        onPressed: () =>
                                            _openInstructorDialog(existing: inst),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            color: Colors.red),
                                        onPressed: () async {
                                          if (inst.instructorId == null) return;
                                          final count = await ResourceService
                                              .instance
                                              .countSchedules(
                                                  instructorId:
                                                      inst.instructorId);
                                          if (!context.mounted) return;
                                          final ok = await confirmDelete(
                                            context,
                                            entity: 'Instructor',
                                            itemLabel: inst.name,
                                            scheduleCount: count,
                                          );
                                          if (!ok) return;
                                          await ResourceService.instance
                                              .deleteInstructor(
                                                  inst.instructorId!);
                                          _loadData();
                                        },
                                      ),
                                    ],
                                  )),
                                ]);
                              }).toList(),
                            ),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }  
}
