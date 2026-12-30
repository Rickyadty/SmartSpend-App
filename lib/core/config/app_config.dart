/// Compile-time environment configuration passed via `--dart-define`.
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );
  static const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');
  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  static const String defaultGeminiModel = 'gemini-3.5-flash-lite';

  static const String aiUnavailableMessage =
      'AI sedang tidak tersedia. Pencatatan dan budget tetap bisa dipakai.';

  static bool get isSupabaseConfigured =>
      supabaseUrl.trim().isNotEmpty && supabaseAnonKey.trim().isNotEmpty;

  static bool get hasCompileTimeGeminiKey => geminiApiKey.trim().isNotEmpty;
}
