import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../theme/responsive.dart';

/// Drop-in replacement for [DataTable].
/// - Tablet / desktop: a table with a always-visible horizontal scrollbar fixed
///   at the bottom of the table, so every column can be reached.
/// - Phone: every row becomes a card (first column = title, last "ACTIONS"
///   column = buttons), so nothing needs sideways scrolling.
class AdaptiveDataTable extends StatefulWidget {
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

  @override
  State<AdaptiveDataTable> createState() => _AdaptiveDataTableState();

  static String _label(DataColumn c) {
    final w = c.label;
    return w is Text ? (w.data ?? '') : '';
  }
}

class _AdaptiveDataTableState extends State<AdaptiveDataTable> {
  final ScrollController _horizontal = ScrollController();
  final ScrollController _vertical = ScrollController();

  @override
  void dispose() {
    _horizontal.dispose();
    _vertical.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!Responsive.isPhone(context)) return _buildTable(context);
    return _buildCards(context);
  }

  Widget _buildTable(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Inside a bounded area (e.g. an Expanded card) use all of it,
        // otherwise cap the height so the bottom scrollbar stays on screen.
        final maxHeight = constraints.hasBoundedHeight
            ? constraints.maxHeight
            : math.min(MediaQuery.sizeOf(context).height * 0.65, 560.0);
        final minWidth =
            constraints.hasBoundedWidth ? constraints.maxWidth : 0.0;

        return ScrollbarTheme(
          data: ScrollbarThemeData(
            thickness: const WidgetStatePropertyAll(10),
            radius: const Radius.circular(8),
            thumbVisibility: const WidgetStatePropertyAll(true),
            trackVisibility: const WidgetStatePropertyAll(true),
            thumbColor: WidgetStatePropertyAll(
                AppColors.orange.withValues(alpha: 0.85)),
            trackColor:
                WidgetStatePropertyAll(AppColors.navy.withValues(alpha: 0.06)),
            trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Scrollbar(
              controller: _horizontal,
              child: SingleChildScrollView(
                controller: _horizontal,
                scrollDirection: Axis.horizontal,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: minWidth),
                  child: Scrollbar(
                    controller: _vertical,
                    child: SingleChildScrollView(
                      controller: _vertical,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: DataTable(
                          columns: widget.columns,
                          rows: widget.rows,
                          headingRowColor: widget.headingRowColor,
                          dataRowMaxHeight: widget.dataRowMaxHeight,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCards(BuildContext context) {
    final labels = widget.columns.map(AdaptiveDataTable._label).toList();
    final actionsIndex = labels.lastIndexOf('ACTIONS');
    int titleIndex = 0;
    for (int i = 0; i < labels.length; i++) {
      if (labels[i] != 'ID' && !labels[i].endsWith(' ID')) {
        titleIndex = i;
        break;
      }
    }

    final cards = [
      for (final row in widget.rows)
        _RowCard(
          labels: labels,
          row: row,
          titleIndex: titleIndex,
          actionsIndex: actionsIndex,
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.hasBoundedHeight) {
          return ListView(
            padding: const EdgeInsets.all(10),
            children: cards,
          );
        }
        return Padding(
          padding: const EdgeInsets.all(10),
          child: Column(children: cards),
        );
      },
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
