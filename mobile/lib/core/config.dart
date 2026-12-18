/// Sunucu adresi ve anahtar koda gömülmez, derleme sırasında verilir:
///   flutter run --dart-define-from-file=env.json
/// Türkiye'deki sunucuya geçince sadece env.json değişir.
class AppConfig {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const privacyUrl = 'https://www.esfyapi.tr/gizlilik-politikasi';
  static const kvkkUrl = 'https://www.esfyapi.tr/kvkk';

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
