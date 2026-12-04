import 'package:flutter/material.dart';
import '../constants/schedule_constants.dart';
import '../models/room_model.dart';
import '../services/resource_service.dart';
import '../widgets/confirm_delete.dart';
import '../widgets/adaptive_data_table.dart';
import '../theme/responsive.dart';

class RoomsScreen extends StatefulWidget {
  const RoomsScreen({super.key});

  @override
  State<RoomsScreen> createState() => _RoomsScreenState();
}

class _RoomsScreenState extends State<RoomsScreen> {
  List<RoomModel> _allRooms = [];
  String _searchQuery = '';
  String _statusFilter = 'All Status';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    setState(() => _isLoading = true);
    final data = await ResourceService.instance.getRooms();
    if (!mounted) return;
    setState(() {
      _allRooms = data;
      _isLoading = false;
    });
  }

  List<RoomModel> get _filteredRooms {
    return _allRooms.where((r) {
      final matchesSearch =
          r.roomName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              r.location.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesStatus =
          _statusFilter == 'All Status' || r.status == _statusFilter;
      return matchesSearch && matchesStatus;
    }).toList();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Available':
        return Colors.green;
      case 'In Use':
        return Colors.amber.shade800;
      case 'Maintenance':
        return Colors.grey.shade700;
      default:
        return Colors.blueGrey;
    }
  }

  void _openRoomDialog({RoomModel? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.roomName ?? '');
    final capCtrl =
        TextEditingController(text: existing?.capacity.toString() ?? '30');
    final locCtrl = TextEditingController(text: existing?.location ?? '');
    String selectedStatus = existing?.status ?? 'Available';
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title:
              Text(isEdit ? 'Edit Room (ID: ${existing.roomId})' : 'Add Room'),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Room Name (e.g., Lab 1, Room 201)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: capCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Seating Capacity',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) {
                        final n = int.tryParse(v ?? '');
                        if (n == null || n <= 0) return 'Enter valid capacity';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedStatus,
                      decoration: const InputDecoration(
                        labelText: 'Status',
                        border: OutlineInputBorder(),
                      ),
                      items: ScheduleConstants.roomStatuses
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text(s, overflow: TextOverflow.ellipsis),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => selectedStatus = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: locCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Location (e.g., Building A, Floor 1)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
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
                final room = RoomModel(
                  roomId: existing?.roomId,
                  roomName: nameCtrl.text.trim(),
                  capacity: int.parse(capCtrl.text.trim()),
                  status: selectedStatus,
                  location: locCtrl.text.trim(),
                );
                try {
                  if (isEdit) {
                    await ResourceService.instance.updateRoom(room);
                  } else {
                    await ResourceService.instance.insertRoom(room);
                  }
                  if (!ctx.mounted) return;
                  Navigator.pop(ctx);
                  _loadRooms();
                } catch (e) {
                  if (!ctx.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error saving room: $e'),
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
    final total = _allRooms.length;
    final available = _allRooms.where((r) => r.status == 'Available').length;
    final inUse = _allRooms.where((r) => r.status == 'In Use').length;
    final maintenance =
        _allRooms.where((r) => r.status == 'Maintenance').length;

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
                      'Rooms',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF022249),
                      ),
                    ),
                    Text('Manage room information, IDs, and availability'),
                  ],
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF022249),
                ),
                onPressed: () => _openRoomDialog(),
                icon: const Icon(Icons.add),
                label: const Text('Add Room'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              Chip(label: Text('Total Rooms: $total')),
              Chip(
                backgroundColor: Colors.green.shade50,
                label: Text('Available: $available'),
              ),
              Chip(
                backgroundColor: Colors.amber.shade50,
                label: Text('In Use: $inUse'),
              ),
              Chip(
                backgroundColor: Colors.grey.shade200,
                label: Text('Maintenance: $maintenance'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, constraints) {
              final searchField = TextField(
                decoration: const InputDecoration(
                  hintText: 'Search rooms by name or location...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                onChanged: (v) => setState(() => _searchQuery = v),
              );

              final statusDropdown = DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _statusFilter,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: ['All Status', ...ScheduleConstants.roomStatuses]
                    .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(s, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _statusFilter = v);
                },
              );

              if (constraints.maxWidth < 600) {
                return Column(
                  children: [
                    searchField,
                    const SizedBox(height: 12),
                    statusDropdown,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(flex: 2, child: searchField),
                  const SizedBox(width: 12),
                  Expanded(child: statusDropdown),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredRooms.isEmpty
                    ? const Center(
                        child: Text('No rooms found. Click "+ Add Room".'),
                      )
                    : Card(
                        child: SingleChildScrollView(
                          
                          child: SingleChildScrollView(
                            child: AdaptiveDataTable(
                              columns: const [
                                DataColumn(label: Text('ROOM ID')),
                                DataColumn(label: Text('ROOM NAME')),
                                DataColumn(label: Text('CAPACITY')),
                                DataColumn(label: Text('STATUS')),
                                DataColumn(label: Text('LOCATION')),
                                DataColumn(label: Text('ACTIONS')),
                              ],
                              rows: _filteredRooms.map((r) {
                                return DataRow(cells: [
                                  DataCell(Text('#${r.roomId}')),
                                  DataCell(Text(
                                    r.roomName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold),
                                  )),
                                  DataCell(Text('${r.capacity}')),
                                  DataCell(
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: _statusColor(r.status)
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        r.status,
                                        style: TextStyle(
                                          color: _statusColor(r.status),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),
                                  DataCell(Text(r.location)),
                                  DataCell(Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined,
                                            color: Colors.blue),
                                        onPressed: () =>
                                            _openRoomDialog(existing: r),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            color: Colors.red),
                                        onPressed: () async {
                                          if (r.roomId == null) return;
                                          final count = await ResourceService
                                              .instance
                                              .countSchedules(roomId: r.roomId);
                                          if (!context.mounted) return;
                                          final ok = await confirmDelete(
                                            context,
                                            entity: 'Room',
                                            itemLabel: r.roomName,
                                            scheduleCount: count,
                                          );
                                          if (!ok) return;
                                          await ResourceService.instance
                                              .deleteRoom(r.roomId!);
                                          _loadRooms();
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
