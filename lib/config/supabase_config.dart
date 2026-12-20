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

  static const String url = 'PASTE_SUPABASE_URL_HERE';
  static const String anonKey = 'PASTE_SUPABASE_ANON_KEY_HERE';

  /// true لما القيمتين يكونوا متغيرين فعلاً.
  static bool get isConfigured =>
      !url.startsWith('PASTE_') &&
      !anonKey.startsWith('PASTE_') &&
      url.startsWith('http');
}
