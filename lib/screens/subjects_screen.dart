import 'package:flutter/material.dart';
import '../constants/schedule_constants.dart';
import '../models/subject_model.dart';
import '../services/resource_service.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/adaptive_data_table.dart';
import '../theme/responsive.dart';

class SubjectsScreen extends StatefulWidget{
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectScreenState();
 }

 class _SubjectScreenState extends State<SubjectsScreen> {
  List<SubjectModel> _allSubjects = [];
  String _searchQuery = '';
  String _selectedDepartment = 'All Departments';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSubjects();
  }

  Future<void> _loadSubjects() async {
    setState(() => _isLoading = true);
    final data = await ResourceService.instance.getSubjects();
    if (!mounted) return;
    setState(() {
      _allSubjects = data;
      _isLoading = false;
    });
  }

  List<SubjectModel> get _filteredSubjects {
    return _allSubjects.where((s) {
      final matchesSearch =
        s.subjectCode.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.subjectName.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesDept = _selectedDepartment == 'All Departments' ||
        s.department == _selectedDepartment;
      return matchesSearch && matchesDept;
    }).toList();
  }

  List<String> get _departments {
    final set = _allSubjects.map((s) => s.department).toSet().toList()..sort();
    return ['All Departments', ...set];
  }

  void _openSubjectDialog({SubjectModel? existing}) {
    final isEdit = existing != null;
    final codeCtrl = TextEditingController(text: existing?.subjectCode ?? '');
    final nameCtrl = TextEditingController(text: existing?.subjectName ?? '');
    String? selectedDepartment = existing?.department;
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    int selectedUnits = existing?.units ?? 3;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(isEdit ? 'Edit Subject' : 'Add Subject'),
          content: SizedBox(
            width: 420,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: codeCtrl,
                      enabled: !isEdit,
                      decoration: const InputDecoration(
                        labelText: 'Subject Code (e.g., CS 101)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Subject Name',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: selectedUnits,
                      decoration: const InputDecoration(
                        labelText: 'Credit Units',
                        border: OutlineInputBorder(),
                      ),
                      items: [1, 2, 3, 4, 5, 6]
                          .map((u) => DropdownMenuItem(
                                value: u,
                                child: Text('$u ${u == 1 ? 'Unit' : 'Units'}'),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() => selectedUnits = val);
                        }
                      },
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
                      onChanged: (val) =>
                          setDialogState(() => selectedDepartment = val),
                      validator: (v) => v == null ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Description (Optional)',
                        border: OutlineInputBorder(),
                      ),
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
                final subject = SubjectModel(
                  subjectCode: codeCtrl.text.trim().toUpperCase(),
                  subjectName: nameCtrl.text.trim(),
                  units: selectedUnits,
                  department: selectedDepartment!,
                  description: descCtrl.text.trim().isEmpty
                      ? null
                      : descCtrl.text.trim(),
                );
                try {
                  if (isEdit) {
                    await ResourceService.instance.updateSubject(subject);
                  } else {
                    await ResourceService.instance.insertSubject(subject);
                  }
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  _loadSubjects();
                } catch (e) {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error saving subject: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteSubject(SubjectModel subject) async {
    final count = await ResourceService.instance
        .countSchedules(subjectCode: subject.subjectCode);
    if (!mounted) return;
    final ok = await confirmDelete(
      context,
      entity: 'Subject',
      itemLabel: '${subject.subjectCode} - ${subject.subjectName}',
      scheduleCount: count,
    );
    if (!ok) return;
    await ResourceService.instance.deleteSubject(subject.subjectCode);
    _loadSubjects();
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
                      'Subjects',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF022249),
                      ),
                    ),
                    Text('Manage subjects used in class scheduling'),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF022249),
                ),
                onPressed: () => _openSubjectDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add Subject'),
              ),
            ],
          ),
          const SizedBox(height: 20),
           LayoutBuilder(
            builder: (context, constraints) {
              final searchField = TextField(
                decoration: const InputDecoration(
                  hintText: 'Search subjects by code or name...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              );

              final deptDropdown = DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _departments.contains(_selectedDepartment)
                    ? _selectedDepartment
                    : 'All Departments',
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: _departments
                    .map((d) => DropdownMenuItem(
                          value: d,
                          child: Text(d, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedDepartment = v);
                },
              );

              if (constraints.maxWidth < 600) {
                return Column(
                  children: [
                    searchField,
                    const SizedBox(height: 12),
                    deptDropdown,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 2, child: searchField),
                  const SizedBox(width: 12),
                  Expanded(child: deptDropdown),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredSubjects.isEmpty
                    ? const Center(
                        child: Text('No subjects found. Click "+ Add Subject".'),
                      )
                    : Card(
                        child: SingleChildScrollView(
                          
                          child: SingleChildScrollView(
                            child: AdaptiveDataTable(
                              columns: const [
                                DataColumn(label: Text('CODE')),
                                DataColumn(label: Text('SUBJECT NAME')),
                                DataColumn(label: Text('UNITS')),
                                DataColumn(label: Text('DEPARTMENT')),
                                DataColumn(label: Text('ACTIONS')),
                              ],
                              rows: _filteredSubjects.map((s) {
                                return DataRow(cells: [
                                  DataCell(Text(
                                    s.subjectCode,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  )),
                                  DataCell(Text(s.subjectName)),
                                  DataCell(Text('${s.units}')),
                                  DataCell(Text(s.department)),
                                  DataCell(Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined,
                                            color: Colors.blue),
                                        onPressed: () =>
                                            _openSubjectDialog(existing: s),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            color: Colors.red),
                                        onPressed: () => _deleteSubject(s),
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
 
