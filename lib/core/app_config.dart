/// Konfigurasi koneksi Supabase yang dibaca saat kompilasi via `--dart-define`.
class AppConfig {
  /// URL proyek Supabase dari `--dart-define=SUPABASE_URL=...`.
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Anon / publishable key Supabase dari `--dart-define=SUPABASE_ANON_KEY=...`.
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// URL proyek Supabase untuk instance konfigurasi ini.
  final String url;

  /// Anon key Supabase untuk instance konfigurasi ini.
  final String anonKey;

  /// Membuat konfigurasi dengan nilai [url] dan [anonKey] eksplisit.
  const AppConfig({required this.url, required this.anonKey});

  /// Membaca konfigurasi bawaan dari environment `--dart-define`.
  const AppConfig.fromEnvironment()
      : url = supabaseUrl,
        anonKey = supabaseAnonKey;

  /// Mengembalikan `true` jika seluruh konfigurasi valid.
  bool get isValid => validate() == null;

  /// Memvalidasi URL dan anon key, mengembalikan pesan error jika tidak valid.
  String? validate() {
    final trimmedUrl = url.trim();
    if (trimmedUrl.isEmpty) {
      return 'SUPABASE_URL belum diisi melalui --dart-define.';
    }

    final uri = Uri.tryParse(trimmedUrl);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      return 'SUPABASE_URL tidak valid (harus URL http/https yang sah).';
    }

    final trimmedKey = anonKey.trim();
    if (trimmedKey.isEmpty) {
      return 'SUPABASE_ANON_KEY belum diisi melalui --dart-define.';
    }

    if (trimmedKey.toLowerCase().contains('service_role')) {
      return 'Jangan gunakan service_role key di aplikasi klien.';
    }

    return null;
  }
}
