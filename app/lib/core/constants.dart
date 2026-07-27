/// Configure as chaves do Supabase para usar o banco na nuvem.
/// Com URL/anonKey vazios, o app roda em **modo demo** (dados locais).
class AppConstants {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: '',
  );
  static const supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static bool get useSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  static const fallbackEmpresaNome = 'Pepedo Estética Automotiva';
  static const brandLogoAsset = 'assets/branding/pepedo_logo.png';
  static const fallbackWhatsapp = '5562999913108';
}
