import 'package:flutter/foundation.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/repositories/auth_repository.dart';

/// Mengelola state sesi autentikasi, proses daftar, dan proses masuk pemilik kos.
class AuthProvider extends ChangeNotifier {
  final AuthRepository _repository;

  OwnerProfile? _profile;
  bool _isLoading = false;
  String? _errorMessage;
  bool _isAuthenticated = false;

  /// Membuat [AuthProvider] dengan optional [repository].
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthRepository() {
    _isAuthenticated = _safeIsLoggedIn();
  }

  /// Profil pemilik kos yang sedang login (`null` bila belum dimuat atau tidak ada).
  OwnerProfile? get profile => _profile;

  /// Bernilai `true` saat proses daftar atau masuk sedang berjalan.
  bool get isLoading => _isLoading;

  /// Pesan error terakhir dari proses autentikasi, atau `null` bila tidak ada.
  String? get errorMessage => _errorMessage;

  /// Bernilai `true` apabila pemilik memiliki sesi login aktif.
  bool get isLoggedIn => _isAuthenticated;

  /// ID pemilik yang sedang aktif, atau `null` bila belum login.
  String? get currentUserId => _profile?.id ?? _safeCurrentUserId();

  /// Menghapus pesan error autentikasi saat ini.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Menyinkronkan status sesi dari [AuthRepository] dan memuat profil pemilik bila login.
  Future<void> refreshSession() async {
    _isAuthenticated = _safeIsLoggedIn();
    if (_isAuthenticated) {
      try {
        _profile = await _repository.fetchCurrentProfile();
      } catch (_) {
        // Biarkan dashboard tetap terbuka walau profil gagal dimuat sementara.
      }
    } else {
      _profile = null;
    }
    notifyListeners();
  }

  /// Mendaftarkan pemilik kos baru tanpa verifikasi email.
  Future<bool> register({
    required String fullName,
    required String whatsapp,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.signUp(
        fullName: fullName,
        whatsapp: whatsapp,
        email: email,
        password: password,
      );
      _profile = created;
      _isAuthenticated = true;
      _errorMessage = null;
      return true;
    } on AuthRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mendaftar.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Masuk sebagai pemilik kos dengan email dan password.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final loaded = await _repository.signIn(
        email: email,
        password: password,
      );
      _profile = loaded;
      _isAuthenticated = true;
      _errorMessage = null;
      return true;
    } on AuthRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat masuk.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool _safeIsLoggedIn() {
    try {
      return _repository.isLoggedIn;
    } catch (_) {
      return false;
    }
  }

  String? _safeCurrentUserId() {
    try {
      return _repository.currentUserId;
    } catch (_) {
      return null;
    }
  }
}
