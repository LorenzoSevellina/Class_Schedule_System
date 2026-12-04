import 'package:flutter/material.dart';
import '../constants/schedule_constants.dart';
import '../models/section_model.dart';
import '../services/resource_service.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/adaptive_data_table.dart';
import '../theme/responsive.dart';

class SectionsScreen extends StatefulWidget {
  const SectionsScreen({super.key});

  @override
  State<SectionsScreen> createState() => _SectionsScreenState();
}

class _SectionsScreenState extends State<SectionsScreen> {
  List<SectionModel> _sections = [];
  String _searchQuery = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSections();
  }

  Future<void> _loadSections() async {
    setState(() => _isLoading = true);
    final data = await ResourceService.instance.getSections();
    if (!mounted) return;
    setState(() {
      _sections = data;
      _isLoading = false;
    });
  }

  List<SectionModel> get _filteredSections {
    return _sections.where((s) {
      final q = _searchQuery.toLowerCase();
      return s.sectionName.toLowerCase().contains(q) ||
          s.gradeLevel.toLowerCase().contains(q) ||
          (s.department ?? '').toLowerCase().contains(q);
    }).toList();
  }

  void _openSectionDialog({SectionModel? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.sectionName ?? '');
    final levelCtrl = TextEditingController(text: existing?.gradeLevel ?? '');
    String? selectedDepartment = existing?.department;
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isEdit
            ? 'Edit Section (ID: ${existing.sectionId})'
            : 'Add Section'),
        content: SizedBox(
          width: 380,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Section Name (e.g., ICT 12-A, BSCS 1-A)',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: levelCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Grade / Year Level (e.g., Grade 12, 1st Year)',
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
                    helperText:
                        'Only this department\'s subjects (and General Education) can be scheduled for this section',
                    helperMaxLines: 3,
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    ...ScheduleConstants.sectionDepartments,
                    if (selectedDepartment != null &&
                        !ScheduleConstants.sectionDepartments
                            .contains(selectedDepartment))
                      selectedDepartment!,
                  ]
                      .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                      .toList(),
                  onChanged: (v) => selectedDepartment = v,
                  validator: (v) => v == null ? 'Required' : null,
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
              final section = SectionModel(
                sectionId: existing?.sectionId,
                sectionName: nameCtrl.text.trim(),
                gradeLevel: levelCtrl.text.trim(),
                department: selectedDepartment,
              );
              try {
                if (isEdit) {
                  await ResourceService.instance.updateSection(section);
                } else {
                  await ResourceService.instance.insertSection(section);
                }
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                _loadSections();
              } catch (e) {
                if (!ctx.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error saving section: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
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
                      'Sections',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF022249),
                      ),
                    ),
                    Text('Manage student sections, departments, and grade/year levels'),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF022249),
                ),
                onPressed: () => _openSectionDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add Section'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search sections by name, level or department...',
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
                : _filteredSections.isEmpty
                    ? const Center(
                        child: Text('No sections found. Click "+ Add Section".'),
                      )
                    : Card(
                        child: AdaptiveDataTable(
                              columns: const [
                                DataColumn(label: Text('SECTION ID')),
                                DataColumn(label: Text('SECTION NAME')),
                                DataColumn(label: Text('GRADE / YEAR LEVEL')),
                                DataColumn(label: Text('DEPARTMENT')),
                                DataColumn(label: Text('ACTIONS')),
                              ],
                              rows: _filteredSections.map((sec) {
                                return DataRow(cells: [
                                  DataCell(Text('#${sec.sectionId}')),
                                  DataCell(Text(
                                    sec.sectionName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  )),
                                  DataCell(Text(sec.gradeLevel)),
                                  DataCell(Text(
                                    sec.department ?? 'Not assigned',
                                    style: TextStyle(
                                      color: sec.department == null
                                          ? Colors.orange.shade800
                                          : null,
                                    ),
                                  )),
                                  DataCell(Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined,
                                            color: Colors.blue),
                                        onPressed: () =>
                                            _openSectionDialog(existing: sec),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            color: Colors.red),
                                        onPressed: () async {
                                          if (sec.sectionId == null) return;
                                          final count = await ResourceService
                                              .instance
                                              .countSchedules(
                                                  sectionId: sec.sectionId);
                                          if (!context.mounted) return;
                                          final ok = await confirmDelete(
                                            context,
                                            entity: 'Section',
                                            itemLabel: sec.sectionName,
                                            scheduleCount: count,
                                          );
                                          if (!ok) return;
                                          await ResourceService.instance
                                              .deleteSection(sec.sectionId!);
                                          _loadSections();
                                        },
                                      ),
                                    ],
                                  )),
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
