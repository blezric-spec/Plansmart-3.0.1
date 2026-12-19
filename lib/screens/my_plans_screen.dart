import 'package:flutter/material.dart';
import '../plan_pdf.dart';
import '../plan_store.dart';
import '../school_profile.dart';

String _classFull(String c) =>
    c.startsWith('K') ? 'KG ${c.substring(1)}' : 'Basic ${c.length > 1 ? c.substring(1) : c}';

Future<void> _printSaved(BuildContext context, SavedPlan p) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final profile = await SchoolProfile.load();
    await printPlan(
      plan: p.plan,
      indicator: p.indicator,
      className: planClassLabel(p.classLevel),
      subject: p.subject,
      profile: profile,
    );
  } catch (_) {
    messenger.showSnackBar(const SnackBar(
      content: Text('Could not create the PDF. Check your internet and try again.'),
    ));
  }
}

class MyPlansScreen extends StatefulWidget {
  const MyPlansScreen({super.key});
  @override
  State<MyPlansScreen> createState() => _MyPlansScreenState();
}

class _MyPlansScreenState extends State<MyPlansScreen> {
  List<SavedPlan>? _plans;
  bool _loading = true;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  void initState() {
    super.initState();
    _load();
    PlanStore.changes.addListener(_load);
  }

  @override
  void dispose() {
    PlanStore.changes.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final list = await PlanStore.list();
    if (!mounted) return;
    setState(() {
      _plans = list;
      _loading = false;
    });
  }

  String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  Future<void> _delete(SavedPlan p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this plan?'),
        content: Text('${_classFull(p.classLevel)} ${p.subject}, ${p.indicatorCode}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await PlanStore.delete(p);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not delete. Check your internet and try again.'),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final plans = _plans;
    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (plans == null || plans.isEmpty) {
      body = ListView(children: const [
        SizedBox(height: 120),
        Icon(Icons.folder_open_outlined, size: 72, color: Color(0xFF94A3B8)),
        SizedBox(height: 16),
        Center(
          child: Text('No saved plans yet',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
        SizedBox(height: 8),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 32),
          child: Text(
            'Every plan you generate is saved here automatically, so you can open and print it again.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ),
      ]);
    } else {
      body = ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: plans.length,
        itemBuilder: (context, i) {
          final p = plans[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PlanDetailScreen(plan: p)),
              ),
              title: Text(
                '${_classFull(p.classLevel)} • ${p.subject}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${p.indicatorCode}\n${_date(p.createdAt)}${p.pending ? ' • not uploaded yet' : ''}',
              ),
              isThreeLine: true,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Print',
                    icon: const Icon(Icons.print_outlined),
                    onPressed: () => _printSaved(context, p),
                  ),
                  IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(p),
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('My plans')),
      body: RefreshIndicator(onRefresh: _load, child: body),
    );
  }
}

class PlanDetailScreen extends StatelessWidget {
  const PlanDetailScreen({super.key, required this.plan});
  final SavedPlan plan;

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
    final p = plan.plan;
    final ind = plan.indicator;
    return Scaffold(
      appBar: AppBar(
        title: Text(plan.indicatorCode),
        actions: [
          IconButton(
            tooltip: 'Print',
            icon: const Icon(Icons.print_outlined),
            onPressed: () => _printSaved(context, plan),
          ),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('${_classFull(plan.classLevel)} • ${plan.subject}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text('${ind['code'] ?? ''}  ${ind['indicator'] ?? ''}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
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
      ]),
    );
  }
}
