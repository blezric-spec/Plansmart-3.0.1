import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'school_profile.dart';

const _dayNames = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];
const _monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// Short class label printed in the CLASS box: 4, KG 1, JHS 1.
String planClassLabel(String c) {
  if (c.startsWith('K')) return 'KG ${c.substring(1)}';
  final n = int.tryParse(c.length > 1 ? c.substring(1) : '') ?? 0;
  if (n >= 7) return 'JHS ${n - 6}';
  return c.length > 1 ? c.substring(1) : c;
}

/// Full class name used in the app: Basic 4, KG 1, Basic 7 (JHS 1).
String planClassFull(String c) {
  if (c.startsWith('K')) return 'KG ${c.substring(1)}';
  final n = int.tryParse(c.length > 1 ? c.substring(1) : '') ?? 0;
  if (n >= 7) return 'Basic $n (JHS ${n - 6})';
  return 'Basic $n';
}

String dayName(DateTime d) => _dayNames[d.weekday - 1];

String formatLongDate(DateTime d) =>
    '${d.day} ${_monthNames[d.month - 1]} ${d.year}';

/// The Friday of the Monday-to-Sunday week that contains [d].
DateTime fridayOfWeek(DateTime d) =>
    DateTime(d.year, d.month, d.day - (d.weekday - 1) + 4);

Future<Uint8List> buildPlanPdf({
  required Map<String, dynamic> plan,
  required Map<String, dynamic> indicator,
  required String className,
  required String subject,
  SchoolProfile profile = const SchoolProfile(),
}) async {
  late pw.Font regular;
  late pw.Font bold;
  var unicode = true;
  try {
    regular = await PdfGoogleFonts.robotoRegular();
    bold = await PdfGoogleFonts.robotoBold();
  } catch (_) {
    regular = pw.Font.helvetica();
    bold = pw.Font.helveticaBold();
    unicode = false;
  }

  String clean(String s) {
    if (unicode) return s;
    return s
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u201C', '"')
        .replaceAll('\u201D', '"')
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .replaceAll('\u2026', '...')
        .replaceAll('\u2022', '-');
  }

  String bullets(dynamic v) {
    if (v == null) return '';
    if (v is List) {
      final mark = unicode ? '\u2022' : '-';
      return v.map((e) => clean('$mark $e')).join('\n');
    }
    return clean(v.toString());
  }

  String inline(dynamic v) {
    if (v == null) return '';
    if (v is List) return clean(v.map((e) => e.toString()).join(', '));
    return clean(v.toString());
  }

  // Week and date chosen by the teacher.
  final meta = plan['_meta'] is Map
      ? Map<String, dynamic>.from(plan['_meta'] as Map)
      : <String, dynamic>{};
  final weekText = (meta['week'] ?? '').toString();
  final lessonDate = DateTime.tryParse((meta['date'] ?? '').toString());
  final dayText = lessonDate == null ? '' : dayName(lessonDate);
  final dateText = lessonDate == null ? '' : formatLongDate(lessonDate);
  final weekEnding =
      lessonDate == null ? '' : formatLongDate(fridayOfWeek(lessonDate));

  final navy = PdfColor.fromInt(0xFF1E3A8A);
  final tint = PdfColor.fromInt(0xFFEFF6FF);
  final line = PdfColor.fromInt(0xFF94A3B8);

  const size = 9.0;
  final body = pw.TextStyle(font: regular, fontSize: size);
  final strong = pw.TextStyle(font: bold, fontSize: size, color: navy);
  const dots = '....................';

  pw.Widget field(String label, String value) {
    final has = value.trim().isNotEmpty;
    return pw.Padding(
      padding: const pw.EdgeInsets.all(4),
      child: pw.RichText(
        text: pw.TextSpan(
          children: [
            pw.TextSpan(text: '$label ', style: strong),
            pw.TextSpan(text: has ? value : dots, style: body),
          ],
        ),
      ),
    );
  }

  // Each row is a list of cells (fields). Written without nested brackets.
  pw.Widget grid(List rows) {
    return pw.Table(
      border: pw.TableBorder.all(width: 0.6, color: line),
      defaultColumnWidth: const pw.FlexColumnWidth(1),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.top,
      children: [
        for (final r in rows) pw.TableRow(children: [for (final c in r) c]),
      ],
    );
  }

  pw.Widget head(String label) => pw.Container(
        color: navy,
        padding: const pw.EdgeInsets.all(5),
        child: pw.Center(
          child: pw.Text(
            label,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
                font: bold, fontSize: size, color: PdfColors.white),
          ),
        ),
      );

  pw.Widget block(String value) => pw.Padding(
        padding: const pw.EdgeInsets.all(5),
        child: pw.Text(value, style: body),
      );

  pw.Widget dayCell(String v) => pw.Container(
        color: tint,
        padding: const pw.EdgeInsets.all(4),
        child: pw.Center(
          child: pw.Text(
            v.length > 3 ? v.substring(0, 3) : v,
            style: pw.TextStyle(font: bold, fontSize: size, color: navy),
          ),
        ),
      );

  final indicatorText =
      clean('${indicator['code'] ?? ''}  ${indicator['indicator'] ?? ''}'.trim());

  final banner = pw.Container(
    width: double.infinity,
    padding: const pw.EdgeInsets.symmetric(vertical: 9),
    decoration: pw.BoxDecoration(
      color: navy,
      borderRadius: pw.BorderRadius.circular(6),
    ),
    child: pw.Column(
      children: [
        pw.Text(
          'GHANA EDUCATION SERVICE',
          style: pw.TextStyle(
              font: bold, fontSize: 13, color: PdfColors.white),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          'LEARNER PLAN',
          style: pw.TextStyle(
              font: regular, fontSize: 9, color: PdfColors.white),
        ),
      ],
    ),
  );

  final infoBox = pw.Container(
    padding: const pw.EdgeInsets.all(5),
    decoration: pw.BoxDecoration(
      color: tint,
      borderRadius: pw.BorderRadius.circular(6),
      border: pw.Border.all(color: line, width: 0.6),
    ),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        field('DISTRICT:', clean(profile.district)),
        field('SCHOOL:', clean(profile.school)),
        pw.Row(children: [
          pw.Expanded(
              child: field('ACADEMIC YEAR:', clean(profile.academicYear))),
          pw.Expanded(child: field('TERM:', clean(profile.term))),
        ]),
        field('WEEK:', weekText),
        pw.Row(children: [
          pw.Expanded(child: field('SUBJECT:', clean(subject))),
          pw.Expanded(child: field('CLASS:', clean(className))),
        ]),
      ],
    ),
  );

  final phases = pw.Table(
    border: pw.TableBorder.all(width: 0.6, color: line),
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.full,
    columnWidths: {
      0: const pw.FixedColumnWidth(40),
      1: const pw.FlexColumnWidth(1),
      2: const pw.FlexColumnWidth(1.4),
      3: const pw.FlexColumnWidth(1),
    },
    children: [
      pw.TableRow(children: [
        head('DAY'),
        head('PHASE 1:\nSTARTER'),
        head('PHASE 2:\nMAIN'),
        head('PHASE 3:\nPLENARY / REFLECTION'),
      ]),
      pw.TableRow(children: [
        dayCell(dayText),
        block(bullets(plan['starter'])),
        block(bullets(plan['main'])),
        block(bullets(plan['plenary'])),
      ]),
    ],
  );

  final doc = pw.Document(title: 'Learner plan');
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      build: (context) => [
        banner,
        pw.SizedBox(height: 8),
        infoBox,
        pw.SizedBox(height: 8),
        grid([
          [
            field('WEEK ENDING:', weekEnding),
            field('CLASS SIZE:', clean(profile.classSize)),
          ],
        ]),
        grid([
          [
            field('DAY:', dayText),
            field('DATE:', dateText),
            field('PERIOD:', ''),
            field('LESSON:', ''),
          ],
        ]),
        grid([
          [
            field('STRAND:', clean(plan['strand']?.toString() ?? '')),
            field('SUB-STRAND:', clean(plan['sub_strand']?.toString() ?? '')),
          ],
          [
            field('INDICATOR:', indicatorText),
            field('CONTENT STANDARD:',
                clean(plan['content_standard']?.toString() ?? '')),
          ],
        ]),
        grid([
          [
            field('PERFORMANCE INDICATOR:',
                clean(plan['performance_indicator']?.toString() ?? '')),
          ],
        ]),
        grid([
          [
            field('CORE COMPETENCES:', inline(plan['core_competences'])),
            field('KEYWORDS:', inline(plan['keywords'])),
          ],
          [
            field('T.L.R.(s):', inline(plan['tlr'])),
            field('REF:', clean(plan['ref']?.toString() ?? '')),
          ],
        ]),
        phases,
        pw.SizedBox(height: 14),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: field('Writer:', clean(profile.writer))),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  field('Vetted by:', ''),
                  field('Sign:', ''),
                ],
              ),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Center(
          child: pw.Text(
            'Generated with PlanSmart AI',
            style: pw.TextStyle(
                font: regular, fontSize: 7, color: PdfColors.grey600),
          ),
        ),
      ],
    ),
  );
  return doc.save();
}

Future<void> printPlan({
  required Map<String, dynamic> plan,
  required Map<String, dynamic> indicator,
  required String className,
  required String subject,
  SchoolProfile profile = const SchoolProfile(),
}) async {
  final bytes = await buildPlanPdf(
    plan: plan,
    indicator: indicator,
    className: className,
    subject: subject,
    profile: profile,
  );
  await Printing.layoutPdf(
    name: 'Learner plan',
    onLayout: (format) async => bytes,
  );
}
