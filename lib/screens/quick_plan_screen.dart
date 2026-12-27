// Create Plan screen: choose class, subject, week, date and indicator, then Generate.
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../plan_pdf.dart';
import '../plan_store.dart';
import '../school_profile.dart';

class QuickPlanScreen extends StatefulWidget {
  const QuickPlanScreen({super.key});
  @override
  State<QuickPlanScreen> createState() => _QuickPlanScreenState();
}

class _QuickPlanScreenState extends State<QuickPlanScreen> {
  static const subjectsByClass = <String, List<String>>{
    'K1': ['Kindergarten'],
    'K2': ['Kindergarten'],
    'B1': ['Creative Arts', 'English Language', 'Ghanaian Language', 'History', 'Mathematics', 'Our World Our People', 'Religious and Moral Education', 'Science'],
    'B2': ['Creative Arts', 'English Language', 'Ghanaian Language', 'History', 'Mathematics', 'Our World Our People', 'Religious and Moral Education', 'Science'],
    'B3': ['Creative Arts', 'English Language', 'Ghanaian Language', 'History', 'Mathematics', 'Our World Our People', 'Religious and Moral Education', 'Science'],
    'B4': ['Computing', 'Creative Arts', 'English Language', 'French', 'Ghanaian Language', 'History', 'Mathematics', 'Our World Our People', 'Religious and Moral Education', 'Science'],
    'B5': ['Computing', 'Creative Arts', 'English Language', 'French', 'Ghanaian Language', 'History', 'Mathematics', 'Our World Our People', 'Religious and Moral Education', 'Science'],
    'B6': ['Computing', 'Creative Arts', 'English Language', 'French', 'Ghanaian Language', 'History', 'Mathematics', 'Our World Our People', 'Religious and Moral Education', 'Science'],
    'B7': ['Arabic', 'Career Technology', 'Computing', 'Creative Arts and Design', 'English Language', 'French', 'Ghanaian Language', 'Integrated Science', 'Mathematics', 'Physical and Health Education', 'Religious and Moral Education', 'Social Studies'],
    'B8': ['Arabic', 'Career Technology', 'Computing', 'Creative Arts and Design', 'English Language', 'French', 'Ghanaian Language', 'Integrated Science', 'Mathematics', 'Physical and Health Education', 'Religious and Moral Education', 'Social Studies'],
    'B9': ['Arabic', 'Career Technology', 'Computing', 'Creative Arts and Design', 'English Language', 'French', 'Ghanaian Language', 'Integrated Science', 'Mathematics', 'Physical and Health Education', 'Religious and Moral Education', 'Social Studies'],
  };
  static List<String> get classes => subjectsByClass.keys.toList();

  final _code = TextEditingController();
  String _class = 'B4';
  List<String> get subjects => subjectsByClass[_class] ?? [];
  String? _subject;
  int? _week;
  DateTime? _date;
  bool _loading = false;
  bool _printing = false;
  String? _error;
  Map<String, dynamic>? _plan;
  Map<String, dynamic>? _indicator;
  String _planClass = 'B4';
  String? _planSubject;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  String _iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
      helpText: 'Date of your first lesson',
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _generate() async {
    final subject = _subject;
    final code = _code.text.trim();
    if (subject == null || code.isEmpty) {
      setState(() => _error = 'Choose a subject and enter the indicator code.');
      return;
    }
    final level = _class;
    final week = _week;
    final date = _date;
    setState(() {
      _loading = true;
      _error = null;
      _plan = null;
    });
    try {
      final res = await Supabase.instance.client.functions.invoke(
        'generate-plan-v2',
        body: {'class_level': level, 'subject': subject, 'indicator_code': code},
      );
      final data = res.data as Map<String, dynamic>;
      final plan = Map<String, dynamic>.from(data['plan'] as Map);
      plan['_meta'] = {
        'week': week?.toString() ?? '',
        'date': date == null ? '' : _iso(date),
      };
      final indicator = Map<String, dynamic>.from(data['indicator'] as Map);
      setState(() {
        _plan = plan;
        _indicator = indicator;
        _planClass = level;
        _planSubject = subject;
      });
      String? note;
      try {
        final online = await PlanStore.save(
          kind: 'plan',
          classLevel: level,
          subject: subject,
          indicatorCode: code.toUpperCase(),
          plan: plan,
          indicator: indicator,
        );
        note = online
            ? 'Saved to My plans.'
            : 'Saved on this phone. It uploads when you are online.';
      } catch (_) {}
      if (mounted && note != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(note)));
      }
    } on FunctionException catch (e) {
      final d = e.details;
      setState(() => _error = (d is Map && d['error'] != null)
          ? d['error'].toString()
          : 'Could not generate the plan. Check your internet and try again.');
    } catch (_) {
      setState(() => _error = 'Could not generate the plan. Check your internet and try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _printPlan() async {
    final plan = _plan;
    if (plan == null) return;
    setState(() => _printing = true);
    try {
      final profile = await SchoolProfile.load();
      await printPlan(
        plan: plan,
        indicator: _indicator ?? <String, dynamic>{},
        className: planClassLabel(_planClass),
        subject: _planSubject ?? '',
        profile: profile,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not create the PDF. Check your internet and try again.'),
        ));
      }
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  InputDecoration _dec(String label, IconData icon, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 14, offset: Offset(0, 5)),
        ],
      ),
      child: child,
    );
  }

  Widget _section(String title, IconData icon, dynamic value) {
    if (value == null || (value is List && value.isEmpty) || value.toString().isEmpty) {
      return const SizedBox.shrink();
    }
    final lines = value is List ? value.map((e) => '• $e').join('\n') : value.toString();
    return _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFFDBEAFE),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: const Color(0xFF1E40AF)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(title,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ]),
        const SizedBox(height: 10),
        SelectableText(lines, style: const TextStyle(height: 1.4)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _plan;
    final date = _date;
    return Scaffold(
      appBar: AppBar(
        title: const Text('PlanSmart AI'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => Supabase.instance.client.auth.signOut(),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 24), children: [
        _card(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: const [
              Icon(Icons.edit_note, color: Color(0xFF1E40AF)),
              SizedBox(width: 8),
              Text('Lesson details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _class,
              isExpanded: true,
              decoration: _dec('Class', Icons.groups_outlined),
              items: classes
                  .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text(planClassFull(c)),
                      ))
                  .toList(),
              onChanged: (v) => setState(() {
                _class = v ?? _class;
                _subject = null;
              }),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _subject,
              isExpanded: true,
              decoration: _dec('Subject', Icons.menu_book_outlined),
              items: subjects.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (v) => setState(() => _subject = v),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _week,
              isExpanded: true,
              decoration: _dec('Week', Icons.view_week_outlined),
              items: [
                for (var i = 1; i <= 16; i++)
                  DropdownMenuItem(value: i, child: Text('Week $i')),
              ],
              onChanged: (v) => setState(() => _week = v),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              borderRadius: BorderRadius.circular(14),
              child: InputDecorator(
                decoration: _dec('Date of first lesson', Icons.event_outlined),
                child: Text(
                  date == null
                      ? 'Tap to choose a date'
                      : '${dayName(date)}, ${formatLongDate(date)}',
                  style: TextStyle(
                    fontSize: 16,
                    color: date == null ? Colors.black45 : Colors.black87,
                  ),
                ),
              ),
            ),
            if (date != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(children: [
                  const Icon(Icons.flag_outlined, size: 18, color: Color(0xFF1E40AF)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Week ending: Friday, ${formatLongDate(fridayOfWeek(date))}',
                      style: const TextStyle(
                          color: Color(0xFF1E3A8A), fontWeight: FontWeight.w600),
                    ),
                  ),
                ]),
              ),
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              decoration: _dec('Indicator code', Icons.tag,
                  hint: 'e.g. B4.1.1.1.1 or B7.1.1.1.1'),
            ),
            const SizedBox(height: 18),
            FilledButton(
              onPressed: _loading ? null : _generate,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _loading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                    )
                  : const Text('Generate learner plan', style: TextStyle(fontSize: 16)),
            ),
            if (_error != null)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!, style: const TextStyle(color: Color(0xFF991B1B))),
              ),
          ]),
        ),
        if (p != null) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1E3A8A), Color(0xFF2563EB)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${_indicator?['code'] ?? ''}',
                  style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text('${_indicator?['indicator'] ?? ''}',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: FilledButton.icon(
              onPressed: _printing ? null : _printPlan,
              icon: _printing
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.print_outlined),
              label: Text(_printing ? 'Preparing...' : 'Download / Print'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: const Color(0xFFDC2626),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          _section('Strand', Icons.menu_book_outlined, p['strand']),
          _section('Sub-strand', Icons.bookmark_border, p['sub_strand']),
          _section('Content standard', Icons.rule, p['content_standard']),
          _section('Performance indicator', Icons.flag_outlined, p['performance_indicator']),
          _section('Core competences', Icons.psychology_outlined, p['core_competences']),
          _section('Keywords', Icons.key, p['keywords']),
          _section('Teaching and learning resources', Icons.inventory_2_outlined, p['tlr']),
          _section('Phase 1: Starter', Icons.play_circle_outline, p['starter']),
          _section('Phase 2: Main', Icons.school_outlined, p['main']),
          _section('Phase 3: Plenary / Reflection', Icons.forum_outlined, p['plenary']),
        ],
      ]),
    );
  }
}
