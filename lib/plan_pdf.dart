import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'school_profile.dart';

String planClassLabel(String c) => c.startsWith('K')
    ? 'KG ${c.substring(1)}'
    : (c.length > 1 ? c.substring(1) : c);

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

  const size = 9.0;
  final body = pw.TextStyle(font: regular, fontSize: size);
  final strong = pw.TextStyle(font: bold, fontSize: size);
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

  pw.Widget grid(List<List<pw.Widget>> rows) {
    return pw.Table(
      border: pw.TableBorder.all(width: 0.7),
      defaultColumnWidth: const pw.FlexColumnWidth(1),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.top,
      children: [for (final r in rows) pw.TableRow(children: r)],
    );
  }

  pw.Widget head(String label) => pw.Container(
        color: PdfColors.grey200,
        padding: const pw.EdgeInsets.all(4),
        child: pw.Center(
          child: pw.Text(label, style: strong, textAlign: pw.TextAlign.center),
        ),
      );

  pw.Widget block(String value) => pw.Padding(
        padding: const pw.EdgeInsets.all(4),
        child: pw.Text(value, style: body),
      );

  final indicatorText =
      clean('${indicator['code'] ?? ''}  ${indicator['indicator'] ?? ''}'.trim());

  final phases = pw.Table(
    border: pw.TableBorder.all(width: 0.7),
    defaultVerticalAlignment: pw.TableCellVerticalAlignment.top,
    columnWidths: {
      0: const pw.FixedColumnWidth(46),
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
        block(''),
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
        pw.Center(
          child: pw.Text(
            'GHANA EDUCATION SERVICE',
            style: pw.TextStyle(font: bold, fontSize: 13),
          ),
        ),
        pw.SizedBox(height: 6),
        field('DISTRICT:', clean(profile.district)),
        field('SCHOOL:', clean(profile.school)),
        pw.Row(children: [
          pw.Expanded(
              child: field('ACADEMIC YEAR:', clean(profile.academicYear))),
          pw.Expanded(child: field('TERM:', clean(profile.term))),
        ]),
        field('WEEK:', ''),
        pw.Row(children: [
          pw.Expanded(child: field('SUBJECT:', clean(subject))),
          pw.Expanded(child: field('CLASS:', clean(className))),
        ]),
        pw.SizedBox(height: 6),
        grid([
          [
            field('WEEK ENDING:', ''),
            field('CLASS SIZE:', clean(profile.classSize)),
          ],
        ]),
        grid([
          [
            field('DAY:', ''),
            field('DATE:', ''),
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
        pw.SizedBox(height: 12),
        pw.Row(children: [
          pw.Expanded(child: field('Writer:', clean(profile.writer))),
          pw.Expanded(child: field('Vetted by:', '')),
        ]),
        field('Sign:', ''),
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
