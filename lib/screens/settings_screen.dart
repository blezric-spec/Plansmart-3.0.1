import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You will need to sign in again to use the app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign out'),
          ),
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
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          color: Color(0xFF475569),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '';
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
          _heading('COMING SOON'),
          _card(const [
            ListTile(
              leading: Icon(Icons.school_outlined),
              title: Text('School details'),
              subtitle: Text('School, district, academic year and term'),
            ),
            Divider(height: 1),
            ListTile(
              leading: Icon(Icons.calendar_month_outlined),
              title: Text('School timetable'),
              subtitle: Text('Upload your timetable so dates fill in for you'),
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
              subtitle: Text('2.1.0'),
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
            onPressed: () => _confirmSignOut(context),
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
