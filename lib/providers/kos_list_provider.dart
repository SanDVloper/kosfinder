import 'package:flutter/foundation.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

/// Mengelola state daftar kos publik pada layar utama pencari.
class KosListProvider extends ChangeNotifier {
  final KosRepository _repository;

  List<KosModel> _items = const <KosModel>[];
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasLoaded = false;

  /// Membuat [KosListProvider] dengan optional [repository].
  KosListProvider({KosRepository? repository})
      : _repository = repository ?? KosRepository();

  /// Daftar kos publik yang sudah dimuat.
  List<KosModel> get items => List<KosModel>.unmodifiable(_items);

  /// Menandai apakah pengambilan data sedang berlangsung.
  bool get isLoading => _isLoading;

  /// Pesan kesalahan terakhir jika pemuatan gagal, atau `null` bila sukses.
  String? get errorMessage => _errorMessage;

  /// Menandai apakah pemuatan awal pernah selesai dijalankan.
  bool get hasLoaded => _hasLoaded;

  /// Bernilai `true` saat tidak sedang memuat, tanpa error, dan daftar kos kosong.
  bool get isEmpty => !_isLoading && _errorMessage == null && _items.isEmpty;

  /// Memuat daftar kos publik dari [KosRepository].
  Future<void> loadKos() async {
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repository.fetchPublicKos();
      _items = fetched;
      _errorMessage = null;
    } on KosRepositoryException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat daftar kos.';
    } finally {
      _isLoading = false;
      _hasLoaded = true;
      notifyListeners();
    }
  }
}
