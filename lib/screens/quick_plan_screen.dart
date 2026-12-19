// Create Plan screen: choose class and subject, type indicator, tap Generate.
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
  };
  static List<String> get classes => subjectsByClass.keys.toList();

  final _code = TextEditingController();
  String _class = 'B4';
  List<String> get subjects => subjectsByClass[_class] ?? [];
  String? _subject;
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

  Future<void> _generate() async {
    final subject = _subject;
    final code = _code.text.trim();
    if (subject == null || code.isEmpty) {
      setState(() => _error = 'Choose a subject and enter the indicator code.');
      return;
    }
    final level = _class;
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

  Widget _section(String title, dynamic value) {
    if (value == null || (value is List && value.isEmpty) || value.toString().isEmpty) {
      return const SizedBox.shrink();
    }
    final lines = value is List ? value.map((e) => '• $e').join('\n') : value.toString();
    return Card(
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),
          SelectableText(lines),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _plan;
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
      body: ListView(padding: const EdgeInsets.all(16), children: [
        DropdownButtonFormField<String>(
          value: _class,
          decoration: const InputDecoration(labelText: 'Class', border: OutlineInputBorder()),
          items: classes
              .map((c) => DropdownMenuItem(value: c, child: Text(c.startsWith('K') ? 'KG ${c.substring(1)}' : 'Basic ${c.substring(1)}')))
              .toList(),
          onChanged: (v) => setState(() {
            _class = v ?? _class;
            _subject = null;
          }),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _subject,
          decoration: const InputDecoration(labelText: 'Subject', border: OutlineInputBorder()),
          items: subjects.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) => setState(() => _subject = v),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _code,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
              labelText: 'Indicator code', hintText: 'e.g. B4.1.1.1.1 or K1.1.1.1.1', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _loading ? null : _generate,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: _loading
                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Generate', style: TextStyle(fontSize: 16)),
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        if (p != null) ...[
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text('${_indicator?['code']}  ${_indicator?['indicator'] ?? ''}',
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: OutlinedButton.icon(
              onPressed: _printing ? null : _printPlan,
              icon: _printing
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.print_outlined),
              label: Text(_printing ? 'Preparing...' : 'Download / Print'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ),
          _section('Strand', p['strand']),
          _section('Sub-strand', p['sub_strand']),
          _section('Content standard', p['content_standard']),
          _section('Performance indicator', p['performance_indicator']),
          _section('Core competences', p['core_competences']),
          _section('Keywords', p['keywords']),
          _section('Teaching and learning resources', p['tlr']),
          _section('Phase 1: Starter', p['starter']),
          _section('Phase 2: Main', p['main']),
          _section('Phase 3: Plenary / Reflection', p['plenary']),
        ],
      ]),
    );
  }
}
