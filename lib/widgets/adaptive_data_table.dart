import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';

/// Drop-in replacement for [DataTable].
/// - Tablet / desktop: a normal horizontally scrollable DataTable.
/// - Phone: every row becomes a card (first column = title, last "ACTIONS"
///   column = buttons), so nothing needs sideways scrolling.
class AdaptiveDataTable extends StatelessWidget {
  final List<DataColumn> columns;
  final List<DataRow> rows;
  final WidgetStateProperty<Color?>? headingRowColor;
  final double? dataRowMaxHeight;

  const AdaptiveDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.headingRowColor,
    this.dataRowMaxHeight,
  });

  static String _label(DataColumn c) {
    final w = c.label;
    return w is Text ? (w.data ?? '') : '';
  }

  @override
  Widget build(BuildContext context) {
    if (!Responsive.isPhone(context)) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: columns,
          rows: rows,
          headingRowColor: headingRowColor,
          dataRowMaxHeight: dataRowMaxHeight,
        ),
      );
    }

    final labels = columns.map(_label).toList();
    final actionsIndex = labels.lastIndexOf('ACTIONS');
    int titleIndex = 0;
    for (int i = 0; i < labels.length; i++) {
      if (labels[i] != 'ID' && !labels[i].endsWith(' ID')) {
        titleIndex = i;
        break;
      }
    }

    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          for (final row in rows)
            _RowCard(
              labels: labels,
              row: row,
              titleIndex: titleIndex,
              actionsIndex: actionsIndex,
            ),
        ],
      ),
    );
  }
}

class _RowCard extends StatelessWidget {
  final List<String> labels;
  final DataRow row;
  final int titleIndex;
  final int actionsIndex;

  const _RowCard({
    required this.labels,
    required this.row,
    required this.titleIndex,
    required this.actionsIndex,
  });

  @override
  Widget build(BuildContext context) {
    final cells = row.cells;
    final fields = <Widget>[];
    for (int i = 0; i < cells.length; i++) {
      if (i == titleIndex || i == actionsIndex) continue;
      fields.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 104,
              child: Text(
                labels[i],
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: Colors.blueGrey.shade400,
                ),
              ),
            ),
            Expanded(
              child: DefaultTextStyle.merge(
                style: const TextStyle(fontSize: 13.5),
                child: Align(
                    alignment: Alignment.centerLeft, child: cells[i].child),
              ),
            ),
          ],
        ),
      ));
    }

    final selected = row.selected;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 6),
      decoration: BoxDecoration(
        color: selected
            ? AppColors.orange.withValues(alpha: 0.08)
            : const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? AppColors.orange : Colors.blueGrey.shade50,
          width: selected ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 18,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: DefaultTextStyle.merge(
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                  child: cells[titleIndex].child,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ...fields,
          if (actionsIndex >= 0)
            Align(
              alignment: Alignment.centerRight,
              child: cells[actionsIndex].child,
            )
          else
            const SizedBox(height: 6),
        ],
      ),
    );
  }
}
