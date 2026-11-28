import 'package:kosfinder/models/owner_profile.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Pengecualian domain untuk operasi autentikasi dan profil di [AuthRepository].
class AuthRepositoryException implements Exception {
  /// Pesan kesalahan yang jelas untuk ditampilkan ke pengguna.
  final String message;

  /// Menandai apakah error berasal dari gangguan jaringan/koneksi.
  final bool isConnectionError;

  /// Membuat [AuthRepositoryException].
  const AuthRepositoryException(this.message, {this.isConnectionError = false});

  @override
  String toString() => message;
}

/// Repository autentikasi pemilik kos dan pengelolaan profil pada Supabase.
class AuthRepository {
  final SupabaseClient? _client;
  final String? Function()? _currentUserIdOverride;
  final Future<OwnerProfile> Function({
    required String fullName,
    required String whatsapp,
    required String email,
    required String password,
  })? _signUpOverride;
  final Future<OwnerProfile?> Function({
    required String email,
    required String password,
  })? _signInOverride;
  final Future<OwnerProfile?> Function()? _fetchProfileOverride;

  /// Membuat [AuthRepository] dengan optional client atau override untuk unit test.
  AuthRepository({
    this._client,
    this._currentUserIdOverride,
    this._signUpOverride,
    this._signInOverride,
    this._fetchProfileOverride,
  });

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  /// ID pengguna yang sedang login, atau `null` bila belum terautentikasi.
  String? get currentUserId => _currentUserIdOverride != null
      ? _currentUserIdOverride()
      : _supabase.auth.currentUser?.id;

  /// Bernilai `true` apabila sesi pemilik aktif tersedia.
  bool get isLoggedIn => currentUserId != null;

  /// Stream perubahan status autentikasi dari Supabase Auth.
  Stream<AuthState> get onAuthStateChange => _supabase.auth.onAuthStateChange;

  /// Mendaftarkan pemilik baru tanpa verifikasi email dan menyimpan profil ke `public.profiles`.
  Future<OwnerProfile> signUp({
    required String fullName,
    required String whatsapp,
    required String email,
    required String password,
  }) async {
    try {
      if (_signUpOverride != null) {
        return await _signUpOverride(
          fullName: fullName,
          whatsapp: whatsapp,
          email: email,
          password: password,
        );
      }

      final trimmedName = fullName.trim();
      final trimmedWhatsapp = whatsapp.trim();
      final response = await _supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: <String, dynamic>{
          'full_name': trimmedName,
          'whatsapp': trimmedWhatsapp,
        },
      );

      final user = response.user;
      if (user == null) {
        throw const AuthRepositoryException(
          'Pendaftaran gagal. Silakan coba lagi.',
        );
      }

      if (response.session == null) {
        throw const AuthRepositoryException(
          'Pendaftaran berhasil, namun sesi login belum aktif. Pastikan verifikasi email dimatikan di Supabase Auth.',
        );
      }

      final profile = OwnerProfile(
        id: user.id,
        fullName: trimmedName,
        whatsapp: trimmedWhatsapp,
      );

      await _supabase.from('profiles').insert(profile.toInsertJson());
      return profile;
    } catch (e) {
      throw mapError(e);
    }
  }

  /// Masuk menggunakan email & password lalu mengembalikan profil pemilik aktif bila ada.
  Future<OwnerProfile?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      if (_signInOverride != null) {
        return await _signInOverride(email: email, password: password);
      }

      final response = await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      if (response.user == null) {
        throw const AuthRepositoryException('Email atau password salah.');
      }

      return await fetchCurrentProfile();
    } catch (e) {
      throw mapError(e);
    }
  }

  /// Membaca profil pemilik yang sedang login dari tabel `public.profiles`.
  Future<OwnerProfile?> fetchCurrentProfile() async {
    try {
      if (_fetchProfileOverride != null) {
        return await _fetchProfileOverride();
      }

      final uid = currentUserId;
      if (uid == null) return null;

      final row = await _supabase
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();

      if (row == null) return null;
      return OwnerProfile.fromJson(row);
    } catch (e) {
      throw mapError(e);
    }
  }

  /// Memetakan exception dari Supabase Auth, PostgREST, atau jaringan menjadi [AuthRepositoryException].
  static AuthRepositoryException mapError(Object error) {
    if (error is AuthRepositoryException) {
      return error;
    }

    if (error is AuthException) {
      final msgLower = error.message.toLowerCase();
      if (msgLower.contains('already registered') ||
          msgLower.contains('already exists')) {
        return const AuthRepositoryException(
          'Email sudah terdaftar. Silakan masuk atau gunakan email lain.',
        );
      }
      if (msgLower.contains('invalid login credentials') ||
          msgLower.contains('invalid_credentials')) {
        return const AuthRepositoryException('Email atau password salah.');
      }
      if (msgLower.contains('email not confirmed')) {
        return const AuthRepositoryException('Email belum dikonfirmasi.');
      }
      if (_looksLikeConnectionError(error)) {
        return const AuthRepositoryException(
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
          isConnectionError: true,
        );
      }
      return AuthRepositoryException(
        error.message.isNotEmpty ? error.message : 'Autentikasi gagal.',
      );
    }

    if (error is PostgrestException) {
      return AuthRepositoryException(
        'Gagal menyimpan atau membaca profil: ${error.message}',
      );
    }

    if (_looksLikeConnectionError(error)) {
      return const AuthRepositoryException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        isConnectionError: true,
      );
    }

    return const AuthRepositoryException(
      'Terjadi kesalahan pada layanan autentikasi.',
    );
  }

  static bool _looksLikeConnectionError(Object error) {
    final typeName = error.runtimeType.toString().toLowerCase();
    final message = error.toString().toLowerCase();
    return typeName.contains('socket') ||
        typeName.contains('clientexception') ||
        message.contains('socket') ||
        message.contains('clientexception') ||
        message.contains('failed host lookup') ||
        message.contains('connection') ||
        message.contains('network');
  }
}
