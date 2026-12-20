/// إعدادات السيرفر المشترك (Supabase).
///
/// ⬅️ القيمتين اللي تحت هما الحاجة الوحيدة اللي بتتغير.
/// 1. `url`: من Supabase → Project Settings → Data API → Project URL
///    (شكلها: https://xxxxxxxxxxxx.supabase.co)
/// 2. `anonKey`: من نفس الصفحة → Project API keys → `anon` `public`
///
/// لو سبتهم زي ما هما (بيبدأوا بـ PASTE_) التطبيق بيشتغل محلي زي الأول،
/// وشاشة «الطلبات» بتقول إن السيرفر مش متظبط بدل ما تضرب.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = 'https://bsmtghpzfmhrpzfvnugn.supabase.co';
  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJzbXRnaHB6Zm1ocnB6ZnZudWduIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTc3Nzk2MjUsImV4cCI6MjExMzM1NTYyNX0.hchf2U3IJh1YsghXk7WOfsQPVIONxXo4o4hcC1Wx8Sg';

  /// true لما القيمتين يكونوا متغيرين فعلاً.
  static bool get isConfigured =>
      !url.startsWith('PASTE_') &&
      !anonKey.startsWith('PASTE_') &&
      url.startsWith('http');
}
