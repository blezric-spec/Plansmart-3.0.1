import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SchoolProfile {
  const SchoolProfile({
    this.district = '',
    this.school = '',
    this.academicYear = '',
    this.term = '',
    this.classSize = '',
    this.writer = '',
  });

  final String district;
  final String school;
  final String academicYear;
  final String term;
  final String classSize;
  final String writer;

  static String _k(String name) {
    final uid = Supabase.instance.client.auth.currentUser?.id ?? 'anon';
    return 'profile_${uid}_$name';
  }

  static Future<SchoolProfile> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      return SchoolProfile(
        district: p.getString(_k('district')) ?? '',
        school: p.getString(_k('school')) ?? '',
        academicYear: p.getString(_k('year')) ?? '',
        term: p.getString(_k('term')) ?? '',
        classSize: p.getString(_k('size')) ?? '',
        writer: p.getString(_k('writer')) ?? '',
      );
    } catch (_) {
      return const SchoolProfile();
    }
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_k('district'), district);
    await p.setString(_k('school'), school);
    await p.setString(_k('year'), academicYear);
    await p.setString(_k('term'), term);
    await p.setString(_k('size'), classSize);
    await p.setString(_k('writer'), writer);
  }
}
