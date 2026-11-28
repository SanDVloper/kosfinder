import 'package:kosfinder/models/kos_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Pilihan urutan daftar kos publik pada versi 1.
enum KosSortOrder {
  /// Urut berdasarkan waktu dibuat terbaru.
  newest,

  /// Urut berdasarkan harga bulanan termurah.
  cheapest,

  /// Urut berdasarkan harga bulanan termahal.
  mostExpensive,
}

/// Kriteria pencarian, penyaringan, dan pengurutan daftar kos publik.
class KosQueryFilter {
  /// Kata kunci pencarian area (teks bebas).
  final String areaQuery;

  /// Batas bawah harga per bulan (inklusif).
  final int? minPrice;

  /// Batas atas harga per bulan (inklusif).
  final int? maxPrice;

  /// Filter jenis kos (`Putra`, `Putri`, atau `Campur`).
  final String? genderType;

  /// Daftar fasilitas wajib yang harus dimiliki seluruhnya (logika AND).
  final List<String> facilities;

  /// Urutan tampilan daftar kos.
  final KosSortOrder sortOrder;

  /// Membuat [KosQueryFilter].
  const KosQueryFilter({
    this.areaQuery = '',
    this.minPrice,
    this.maxPrice,
    this.genderType,
    this.facilities = const <String>[],
    this.sortOrder = KosSortOrder.newest,
  });

  /// Kata kunci area yang sudah di-trim.
  String get normalizedArea => areaQuery.trim();

  /// Jenis kos yang sudah dinormalisasi (`null` bila kosong).
  String? get normalizedGender {
    final value = genderType?.trim();
    if (value == null || value.isEmpty) return null;
    return value;
  }

  /// Bernilai `true` apabila terdapat minimal satu kriteria cari/filter aktif.
  bool get hasActiveFilters =>
      normalizedArea.isNotEmpty ||
      minPrice != null ||
      maxPrice != null ||
      normalizedGender != null ||
      facilities.isNotEmpty;

  /// Membuat salinan [KosQueryFilter] dengan perubahan tertentu.
  KosQueryFilter copyWith({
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
    return KosQueryFilter(
      areaQuery: areaQuery ?? this.areaQuery,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      genderType: clearGenderType ? null : (genderType ?? this.genderType),
      facilities: facilities != null
          ? List<String>.unmodifiable(facilities)
          : this.facilities,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }
}

/// Pengecualian domain saat mengakses data kos di [KosRepository].
class KosRepositoryException implements Exception {
  /// Pesan kesalahan yang aman ditampilkan ke pengguna.
  final String message;

  /// Menandai apakah error berasal dari gangguan jaringan/koneksi server.
  final bool isConnectionError;

  /// Membuat [KosRepositoryException].
  const KosRepositoryException(this.message, {this.isConnectionError = false});

  @override
  String toString() => message;
}

/// Repository akses data kos pada Supabase.
class KosRepository {
  final SupabaseClient? _client;
  final Future<List<Map<String, dynamic>>> Function()?
      _fetchPublicRowsOverride;
  final Future<List<Map<String, dynamic>>> Function(KosQueryFilter filter)?
      _fetchFilteredPublicRowsOverride;

  /// Membuat [KosRepository] dengan optional client atau override query untuk unit test.
  KosRepository({
    this._client,
    this._fetchPublicRowsOverride,
    this._fetchFilteredPublicRowsOverride,
  });

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  /// Mengambil daftar kos publik sesuai kriteria pencarian, filter, dan urutan pada [filter].
  Future<List<KosModel>> fetchPublicKos({
    KosQueryFilter filter = const KosQueryFilter(),
  }) async {
    try {
      final List<Map<String, dynamic>> rows;
      if (_fetchFilteredPublicRowsOverride != null) {
        rows = await _fetchFilteredPublicRowsOverride(filter);
      } else if (_fetchPublicRowsOverride != null) {
        rows = await _fetchPublicRowsOverride();
      } else {
        var query = _supabase.from('kos').select();

        if (filter.normalizedArea.isNotEmpty) {
          query = query.ilike('area', '%${filter.normalizedArea}%');
        }
        if (filter.minPrice != null) {
          query = query.gte('price_per_month', filter.minPrice!);
        }
        if (filter.maxPrice != null) {
          query = query.lte('price_per_month', filter.maxPrice!);
        }
        if (filter.normalizedGender != null) {
          query = query.eq('gender_type', filter.normalizedGender!);
        }
        if (filter.facilities.isNotEmpty) {
          query = query.contains('facilities', filter.facilities);
        }

        final response = switch (filter.sortOrder) {
          KosSortOrder.newest =>
            await query.order('created_at', ascending: false),
          KosSortOrder.cheapest =>
            await query.order('price_per_month', ascending: true),
          KosSortOrder.mostExpensive =>
            await query.order('price_per_month', ascending: false),
        };

        rows = List<Map<String, dynamic>>.from(response);
      }

      return rows.map(KosModel.fromJson).toList();
    } on KosRepositoryException {
      rethrow;
    } on PostgrestException catch (e) {
      throw KosRepositoryException('Gagal memuat data kos: ${e.message}');
    } catch (e) {
      if (_looksLikeConnectionError(e)) {
        throw const KosRepositoryException(
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
          isConnectionError: true,
        );
      }
      throw const KosRepositoryException(
        'Terjadi kesalahan saat memuat data kos.',
      );
    }
  }

  /// Menerapkan kriteria [filter] pada daftar [items] di memori (konsisten dengan query server).
  static List<KosModel> applyFilter(
    List<KosModel> items,
    KosQueryFilter filter,
  ) {
    final areaLower = filter.normalizedArea.toLowerCase();
    final gender = filter.normalizedGender;

    final filtered = items.where((item) {
      if (areaLower.isNotEmpty &&
          !item.area.toLowerCase().contains(areaLower)) {
        return false;
      }
      if (filter.minPrice != null && item.pricePerMonth < filter.minPrice!) {
        return false;
      }
      if (filter.maxPrice != null && item.pricePerMonth > filter.maxPrice!) {
        return false;
      }
      if (gender != null && item.genderType != gender) {
        return false;
      }
      if (filter.facilities.isNotEmpty &&
          !filter.facilities.every(item.facilities.contains)) {
        return false;
      }
      return true;
    }).toList();

    filtered.sort((a, b) {
      return switch (filter.sortOrder) {
        KosSortOrder.newest => b.createdAt.compareTo(a.createdAt),
        KosSortOrder.cheapest => a.pricePerMonth.compareTo(b.pricePerMonth),
        KosSortOrder.mostExpensive => b.pricePerMonth.compareTo(a.pricePerMonth),
      };
    });

    return filtered;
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
