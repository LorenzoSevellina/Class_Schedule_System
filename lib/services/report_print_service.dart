import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/schedule_model.dart';
import '../models/subject_model.dart';
import '../constants/schedule_constants.dart';

class ReportPrintService {
  static String _format12Hour(String time24) {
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

  static Future<void> printScheduleReport({
    required String reportTitle,
    required String subtitle,
    required List<ScheduleModel> schedules,
    required List<SubjectModel> subjects,
  }) async {
    final doc = pw.Document();

    final unitsByCode = {
      for (final sub in subjects) sub.subjectCode: sub.units,
    };

    final int totalUnits = schedules.fold<int>(
      0,
      (sum, item) => sum + (unitsByCode[item.subjectCode] ?? 0),
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'CLASS SCHEDULING SYSTEM',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromInt(0xFFEA6A12),
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      reportTitle,
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromInt(0xFF022249),
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      subtitle,
                      style: const pw.TextStyle(
                        fontSize: 11,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Total Classes: ${schedules.length}',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Total Units: $totalUnits',
                      style: const pw.TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 14),
            pw.Divider(color: PdfColors.grey400),
            pw.SizedBox(height: 10),
            if (schedules.isEmpty)
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 24),
                child: pw.Center(
                  child: pw.Text(
                    'No schedule records found for the selected criteria.',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                ),
              )
            else
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                  fontSize: 9,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF022249),
                ),
                cellStyle: const pw.TextStyle(fontSize: 9),
                cellPadding: const pw.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 6,
                ),
                headers: const [
                  'Subject Code',
                  'Subject Name',
                  'Teacher Name',
                  'Room Number',
                  'Grade Level / Section',
                  'Day',
                  'Start Time',
                  'End Time',
                ],
                data: schedules.map((s) {
                  return [
                    s.subjectCode,
                    s.subjectName ?? '-',
                    s.instructorName ?? '-',
                    s.roomName ?? '-',
                    s.sectionName ?? '-',
                    ScheduleConstants.normalizeDay(s.day),
                    _format12Hour(s.startTime),
                    _format12Hour(s.endTime),
                  ];
                }).toList(),
              ),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: '${reportTitle.replaceAll(' ', '_')}.pdf',
    );
  }
}
