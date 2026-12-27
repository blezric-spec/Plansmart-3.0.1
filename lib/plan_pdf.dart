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

  pw.Widget grid(List<List
