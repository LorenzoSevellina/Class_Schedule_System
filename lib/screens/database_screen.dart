import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';
import '../widgets/adaptive_data_table.dart';

/// Read-only viewer for the SQLite database, so every saved record
/// (subjects, instructors, rooms, sections, schedules ...) can be checked
/// without any outside tool.
class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({super.key});

  @override
  State<DatabaseScreen> createState() => _DatabaseScreenState();
}

class _DatabaseScreenState extends State<DatabaseScreen> {
  static const int _rowLimit = 500;

  bool _isLoading = true;
  String _dbPath = '';
  Map<String, int> _tableCounts = {};
  String? _selectedTable;
  List<String> _columns = [];
  List<Map<String, Object?>> _rows = [];

  @override
  void initState() {
    super.initState();
    _loadOverview();
  }

  Future<void> _loadOverview() async {
    setState(() => _isLoading = true);
    final db = await DatabaseHelper.instance.database;
    final tables = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' "
      "AND name NOT LIKE 'sqlite_%' ORDER BY name",
    );
    final counts = <String, int>{};
    for (final t in tables) {
      final name = t['name'] as String;
      final r = await db.rawQuery('SELECT COUNT(*) AS c FROM "$name"');
      counts[name] = (r.first['c'] as int?) ?? 0;
    }
    if (!mounted) return;
    _dbPath = db.path;
    _tableCounts = counts;
    _selectedTable ??= counts.containsKey('schedules')
        ? 'schedules'
        : (counts.isNotEmpty ? counts.keys.first : null);
    await _loadTable();
  }

  Future<void> _loadTable() async {
    final table = _selectedTable;
    if (table == null) {
      setState(() => _isLoading = false);
      return;
    }
    final db = await DatabaseHelper.instance.database;
    final info = await db.rawQuery('PRAGMA table_info("$table")');
    final rows = await db.rawQuery('SELECT * FROM "$table" LIMIT $_rowLimit');
    if (!mounted) return;
    setState(() {
      _columns = info.map((c) => c['name'] as String).toList();
      _rows = rows;
      _isLoading = false;
    });
  }

  String _cellText(String column, Object? value) {
    if (value == null) return 'NULL';
    if (column == 'password') return '•••••• (hashed)';
    return value.toString();
  }

  @override
  Widget build(BuildContext context) {
    final total = _selectedTable == null ? 0 : (_tableCounts[_selectedTable] ?? 0);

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
                      'Database',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF022249),
                      ),
                    ),
                    Text('Read-only view of everything saved in the database'),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Refresh',
                onPressed: _loadOverview,
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.navy.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.storage_rounded,
                    color: AppColors.orangeDeep, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: SelectableText(
                    kIsWeb
                        ? 'SQLite database "$_dbPath" - running in the browser, so it is stored in this browser\'s IndexedDB (tied to this address/port).'
                        : 'SQLite file: $_dbPath',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in _tableCounts.entries)
                ChoiceChip(
                  label: Text('${entry.key} (${entry.value})'),
                  selected: _selectedTable == entry.key,
                  onSelected: (_) {
                    setState(() {
                      _selectedTable = entry.key;
                      _isLoading = true;
                    });
                    _loadTable();
                  },
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_selectedTable != null)
            Text(
              total > _rowLimit
                  ? 'Showing the first $_rowLimit of $total rows'
                  : '$total row${total == 1 ? '' : 's'}',
              style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 12.5),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _rows.isEmpty
                    ? const Center(child: Text('This table has no records yet.'))
                    : Card(
                        child: AdaptiveDataTable(
                          columns: [
                            for (final c in _columns)
                              DataColumn(
                                  label: Text(c.replaceAll('_', ' ').toUpperCase())),
                          ],
                          rows: [
                            for (final row in _rows)
                              DataRow(cells: [
                                for (final c in _columns)
                                  DataCell(Text(
                                    _cellText(c, row[c]),
                                    style: row[c] == null
                                        ? const TextStyle(color: Colors.grey)
                                        : null,
                                  )),
                              ]),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
