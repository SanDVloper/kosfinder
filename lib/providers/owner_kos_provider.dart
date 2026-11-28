import 'package:flutter/foundation.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

/// Mengelola state daftar dan operasi CRUD kos milik pemilik yang login.
class OwnerKosProvider extends ChangeNotifier {
  final KosRepository _repository;

  List<KosModel> _items = const <KosModel>[];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  bool _hasLoaded = false;

  /// Membuat [OwnerKosProvider] dengan optional [repository].
  OwnerKosProvider({KosRepository? repository})
      : _repository = repository ?? KosRepository();

  /// Daftar kos milik pemilik yang sedang login.
  List<KosModel> get items => List<KosModel>.unmodifiable(_items);

  /// Bernilai `true` saat daftar kos pemilik sedang dimuat.
  bool get isLoading => _isLoading;

  /// Bernilai `true` saat operasi tambah/ubah/hapus sedang diproses.
  bool get isSubmitting => _isSubmitting;

  /// Pesan kesalahan terakhir dari operasi CRUD pemilik, atau `null` bila sukses.
  String? get errorMessage => _errorMessage;

  /// Menandai apakah pemuatan daftar kos pemilik pernah selesai dijalankan.
  bool get hasLoaded => _hasLoaded;

  /// Bernilai `true` saat tidak sedang memuat, tanpa error, dan daftar kos kosong.
  bool get isEmpty => !_isLoading && _errorMessage == null && _items.isEmpty;

  /// Menghapus pesan error saat ini.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Memuat seluruh kos milik [ownerId].
  Future<void> loadOwnerKos(String ownerId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repository.fetchOwnerKos(ownerId);
      _items = fetched;
      _errorMessage = null;
    } on KosRepositoryException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat daftar kos Anda.';
    } finally {
      _isLoading = false;
      _hasLoaded = true;
      notifyListeners();
    }
  }

  /// Menambahkan kos baru milik [ownerId] lalu menyertakannya di daftar pemilik.
  Future<KosModel?> createKos({
    required String ownerId,
    required KosDraft draft,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.createKos(
        ownerId: ownerId,
        draft: draft,
      );
      _items = <KosModel>[created, ..._items];
      _errorMessage = null;
      return created;
    } on KosRepositoryException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menyimpan kos baru.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Memperbarui data kos [kosId] dan menyinkronkan item di daftar pemilik.
  Future<KosModel?> updateKos({
    required String kosId,
    required KosDraft draft,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.updateKos(kosId: kosId, draft: draft);
      _items = _items
          .map((item) => item.id == kosId ? updated : item)
          .toList();
      _errorMessage = null;
      return updated;
    } on KosRepositoryException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memperbarui data kos.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Memperbarui cepat jumlah kamar kosong pada kos [kosId] (`availableRooms >= 0`)
  /// dan menyinkronkan item di daftar pemilik.
  Future<KosModel?> updateAvailableRooms({
    required String kosId,
    required int availableRooms,
  }) async {
    if (availableRooms < 0) {
      _errorMessage = 'Jumlah kamar kosong tidak boleh negatif (minimal 0).';
      notifyListeners();
      return null;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.updateAvailableRooms(
        kosId: kosId,
        availableRooms: availableRooms,
      );
      _items = _items
          .map((item) => item.id == kosId ? updated : item)
          .toList();
      _errorMessage = null;
      return updated;
    } on KosRepositoryException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memperbarui ketersediaan kamar.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Menghapus permanen kos [kosId] lalu menghapusnya dari daftar pemilik bila berhasil.
  Future<bool> deleteKos(String kosId) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteKos(kosId);
      _items = _items.where((item) => item.id != kosId).toList();
      _errorMessage = null;
      return true;
    } on KosRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menghapus data kos.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
