import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../school_profile.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  SchoolProfile _profile = const SchoolProfile();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final p = await SchoolProfile.load();
    if (mounted) setState(() => _profile = p);
  }

  Future<void> _openDetails() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SchoolDetailsScreen()),
    );
    _loadProfile();
  }

  Future<void> _confirmSignOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to sign in again to use the app.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign out')),
        ],
      ),
    );
    if (ok == true) {
      await Supabase.instance.client.auth.signOut();
    }
  }

  Widget _card(List<Widget> children) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
    );
  }

  Widget _heading(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF475569)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';
    final school = _profile.school.trim();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _heading('ACCOUNT'),
          _card([
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Signed in as'),
              subtitle: Text(email),
            ),
          ]),
          _heading('SCHOOL'),
          _card([
            ListTile(
              leading: const Icon(Icons.school_outlined),
              title: const Text('School details'),
              subtitle: Text(school.isEmpty
                  ? 'Not set yet. Tap to add your school, district, term and name.'
                  : school),
              trailing: const Icon(Icons.chevron_right),
              onTap: _openDetails,
            ),
            const Divider(height: 1),
            const ListTile(
              leading: Icon(Icons.calendar_month_outlined),
              title: Text('School timetable'),
              subtitle: Text('Coming soon: upload your timetable so dates fill in for you'),
            ),
          ]),
          _heading('ABOUT'),
          _card(const [
            ListTile(
              leading: Icon(Icons.auto_awesome_outlined),
              title: Text('PlanSmart AI'),
              subtitle: Text('Smarter Planning. Better Teaching. Brighter Futures.'),
            ),
            Divider(height: 1),
            ListTile(
              leading: Icon(Icons.info_outline),
              title: Text('Version'),
              subtitle: Text('2.2.0'),
            ),
            Divider(height: 1),
            ListTile(
              leading: Icon(Icons.code),
              title: Text('Developed by'),
              subtitle: Text('Emric Tech'),
            ),
          ]),
          const SizedBox(height: 4),
          OutlinedButton.icon(
            onPressed: _confirmSignOut,
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              foregroundColor: const Color(0xFFDC2626),
            ),
          ),
        ],
      ),
    );
  }
}

class SchoolDetailsScreen extends StatefulWidget {
  const SchoolDetailsScreen({super.key});
  @override
  State<SchoolDetailsScreen> createState() => _SchoolDetailsScreenState();
}

class _SchoolDetailsScreenState extends State<SchoolDetailsScreen> {
  final _writer = TextEditingController();
  final _school = TextEditingController();
  final _district = TextEditingController();
  final _year = TextEditingController();
  final _term = TextEditingController();
  final _size = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SchoolProfile.load();
    if (!mounted) return;
    _writer.text = p.writer;
    _school.text = p.school;
    _district.text = p.district;
    _year.text = p.academicYear;
    _term.text = p.term;
    _size.text = p.classSize;
  }

  @override
  void dispose() {
    _writer.dispose();
    _school.dispose();
    _district.dispose();
    _year.dispose();
    _term.dispose();
    _size.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await SchoolProfile(
        district: _district.text.trim(),
        school: _school.text.trim(),
        academicYear: _year.text.trim(),
        term: _term.text.trim(),
        classSize: _size.text.trim(),
        writer: _writer.text.trim(),
      ).save();
      if (!mounted) return;
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('School details saved.')));
    } catch (_) {
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(const SnackBar(content: Text('Could not save. Try again.')));
    }
  }

  Widget _field(String label, TextEditingController c,
      {String? hint, TextInputType? type}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: c,
        keyboardType: type,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('School details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 16),
            child: Text(
              'These details print at the top of every learner plan.',
              style: TextStyle(color: Colors.black54),
            ),
          ),
          _field('Writer (your name)', _writer, hint: 'e.g. Mr. Eric Seyram Zokli'),
          _field('School', _school),
          _field('District', _district),
          _field('Academic year', _year, hint: 'e.g. 2026/2027', type: TextInputType.text),
          _field('Term', _term, hint: 'e.g. 2', type: TextInputType.text),
          _field('Class size', _size, hint: 'Number of learners', type: TextInputType.number),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: _saving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : const Text('Save', style: TextStyle(fontSize: 16)),
          ),
        ],
      ),
    );
  }
}
