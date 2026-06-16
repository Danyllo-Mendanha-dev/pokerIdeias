// Configuracoes do Supabase lidas por variaveis de ambiente em build/runtime.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  // Indica se URL e anon key foram informadas.
  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
