import 'package:flutter/foundation.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

/// Mengelola state daftar, pencarian, filter, dan urutan kos publik.
class KosListProvider extends ChangeNotifier {
  final KosRepository _repository;

  List<KosModel> _items = const <KosModel>[];
  KosQueryFilter _filter = const KosQueryFilter();
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasLoaded = false;
  int _requestSequence = 0;

  /// Membuat [KosListProvider] dengan optional [repository].
  KosListProvider({KosRepository? repository})
      : _repository = repository ?? KosRepository();

  /// Daftar kos publik yang sudah dimuat.
  List<KosModel> get items => List<KosModel>.unmodifiable(_items);

  /// Kriteria pencarian, filter, dan urutan yang sedang aktif.
  KosQueryFilter get filter => _filter;

  /// Kata kunci pencarian area saat ini.
  String get areaQuery => _filter.areaQuery;

  /// Batas harga minimum saat ini.
  int? get minPrice => _filter.minPrice;

  /// Batas harga maksimum saat ini.
  int? get maxPrice => _filter.maxPrice;

  /// Jenis kos terpilih (`Putra`, `Putri`, `Campur`), atau `null` bila semua.
  String? get genderType => _filter.genderType;

  /// Daftar fasilitas baku yang sedang dipilih untuk filter logika AND.
  List<String> get selectedFacilities =>
      List<String>.unmodifiable(_filter.facilities);

  /// Urutan tampilan daftar kos saat ini.
  KosSortOrder get sortOrder => _filter.sortOrder;

  /// Menandai apakah ada kata kunci area atau filter yang sedang aktif.
  bool get hasActiveFilters => _filter.hasActiveFilters;

  /// Menandai apakah pengambilan data sedang berlangsung.
  bool get isLoading => _isLoading;

  /// Pesan kesalahan terakhir jika pemuatan gagal, atau `null` bila sukses.
  String? get errorMessage => _errorMessage;

  /// Menandai apakah pemuatan awal pernah selesai dijalankan.
  bool get hasLoaded => _hasLoaded;

  /// Bernilai `true` saat tidak sedang memuat, tanpa error, dan daftar kos kosong.
  bool get isEmpty => !_isLoading && _errorMessage == null && _items.isEmpty;

  /// Bernilai `true` saat hasil kosong disebabkan pencarian/filter tidak menemukan kecocokan.
  bool get isFilterResultEmpty => isEmpty && hasActiveFilters;

  /// Memuat daftar kos publik dari [KosRepository] sesuai filter aktif.
  Future<void> loadKos() async {
    final requestId = ++_requestSequence;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repository.fetchPublicKos(filter: _filter);
      if (requestId != _requestSequence) return;
      _items = fetched;
      _errorMessage = null;
    } on KosRepositoryException catch (e) {
      if (requestId != _requestSequence) return;
      _errorMessage = e.message;
    } catch (_) {
      if (requestId != _requestSequence) return;
      _errorMessage = 'Terjadi kesalahan saat memuat daftar kos.';
    } finally {
      if (requestId == _requestSequence) {
        _isLoading = false;
        _hasLoaded = true;
        notifyListeners();
      }
    }
  }

  /// Mengubah kata kunci pencarian area lalu memuat ulang daftar kos.
  Future<void> setAreaQuery(String area) {
    _filter = _filter.copyWith(areaQuery: area);
    return loadKos();
  }

  /// Menerapkan kombinasi pencarian, filter, dan urutan lalu memuat ulang daftar kos.
  Future<void> applyFilters({
    String? areaQuery,
    int? minPrice,
    bool clearMinPrice = false,
    int? maxPrice,
    bool clearMaxPrice = false,
    String? genderType,
    bool clearGenderType = false,
    List<String>? facilities,
    KosSortOrder? sortOrder,
  }) {
    final normalizedFacilities = facilities == null
        ? null
        : _deduplicatePreservingOrder(facilities);

    _filter = _filter.copyWith(
      areaQuery: areaQuery,
      minPrice: minPrice,
      clearMinPrice: clearMinPrice,
      maxPrice: maxPrice,
      clearMaxPrice: clearMaxPrice,
      genderType: genderType,
      clearGenderType: clearGenderType,
      facilities: normalizedFacilities,
      sortOrder: sortOrder,
    );
    return loadKos();
  }

  /// Menambah atau menghapus satu fasilitas pada filter lalu memuat ulang daftar kos.
  Future<void> toggleFacility(String facility) {
    final updated = List<String>.from(_filter.facilities);
    if (updated.contains(facility)) {
      updated.remove(facility);
    } else {
      updated.add(facility);
    }
    _filter = _filter.copyWith(facilities: updated);
    return loadKos();
  }

  /// Mengubah urutan daftar kos lalu memuat ulang data.
  Future<void> setSortOrder(KosSortOrder order) {
    _filter = _filter.copyWith(sortOrder: order);
    return loadKos();
  }

  /// Menghapus seluruh pencarian dan filter lalu memuat ulang daftar awal.
  Future<void> resetFilters() {
    _filter = const KosQueryFilter();
    return loadKos();
  }

  static List<String> _deduplicatePreservingOrder(List<String> values) {
    final seen = <String>{};
    final result = <String>[];
    for (final value in values) {
      if (seen.add(value)) {
        result.add(value);
      }
    }
    return result;
  }
}
