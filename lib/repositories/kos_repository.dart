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

/// Payload input form untuk menambah atau mengubah data kos oleh pemilik.
class KosDraft {
  /// Nama kos.
  final String name;

  /// Area kos (teks bebas).
  final String area;

  /// Alamat lengkap kos.
  final String address;

  /// Harga sewa per bulan dalam Rupiah (`> 0`).
  final int pricePerMonth;

  /// Jenis kos (`Putra`, `Putri`, atau `Campur`).
  final String genderType;

  /// Jumlah kamar kosong (`>= 0`).
  final int availableRooms;

  /// Daftar fasilitas baku kos.
  final List<String> facilities;

  /// Nomor WhatsApp kontak kos.
  final String contactWhatsapp;

  /// Deskripsi tambahan (opsional).
  final String? description;

  /// Membuat [KosDraft].
  const KosDraft({
    required this.name,
    required this.area,
    required this.address,
    required this.pricePerMonth,
    required this.genderType,
    required this.availableRooms,
    required this.facilities,
    required this.contactWhatsapp,
    this.description,
  });

  /// Mengonversi draft menjadi map siap kirim untuk `INSERT` atau `UPDATE` Supabase.
  Map<String, dynamic> toPayload({String? ownerId, DateTime? updatedAt}) {
    final trimmedDesc = description?.trim();
    return <String, dynamic>{
      if (ownerId != null) 'owner_id': ownerId.trim(),
      'name': name.trim(),
      'area': area.trim(),
      'address': address.trim(),
      'price_per_month': pricePerMonth,
      'gender_type': genderType.trim(),
      'available_rooms': availableRooms,
      'facilities': List<String>.from(facilities),
      'contact_whatsapp': contactWhatsapp.trim(),
      'description':
          trimmedDesc == null || trimmedDesc.isEmpty ? null : trimmedDesc,
      if (updatedAt != null) 'updated_at': updatedAt.toUtc().toIso8601String(),
    };
  }
}

/// Pengecualian domain saat mengakses data kos di [KosRepository].
class KosRepositoryException implements Exception {
  /// Pesan kesalahan yang aman ditampilkan ke pengguna.
  final String message;

  /// Menandai apakah error berasal dari gangguan jaringan/koneksi server.
  final bool isConnectionError;

  /// Menandai apakah operasi ditolak oleh kebijakan akses (RLS).
  final bool isUnauthorized;

  /// Membuat [KosRepositoryException].
  const KosRepositoryException(
    this.message, {
    this.isConnectionError = false,
    this.isUnauthorized = false,
  });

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
  final Future<List<Map<String, dynamic>>> Function(String ownerId)?
      _fetchOwnerRowsOverride;
  final Future<Map<String, dynamic>> Function(String ownerId, KosDraft draft)?
      _createKosRowOverride;
  final Future<List<Map<String, dynamic>>> Function(
    String kosId,
    KosDraft draft,
  )? _updateKosRowsOverride;
  final Future<List<Map<String, dynamic>>> Function(String kosId)?
      _deleteKosRowsOverride;
  final Future<List<Map<String, dynamic>>> Function(
    String kosId,
    int availableRooms,
  )? _updateAvailableRoomsRowsOverride;

  /// Membuat [KosRepository] dengan optional client atau override query untuk unit test.
  KosRepository({
    this._client,
    this._fetchPublicRowsOverride,
    this._fetchFilteredPublicRowsOverride,
    this._fetchOwnerRowsOverride,
    this._createKosRowOverride,
    this._updateKosRowsOverride,
    this._deleteKosRowsOverride,
    this._updateAvailableRoomsRowsOverride,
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
    } catch (e) {
      throw _mapError(e, fallbackMessage: 'Terjadi kesalahan saat memuat data kos.');
    }
  }

  /// Mengambil daftar seluruh kos milik pemilik dengan ID [ownerId].
  Future<List<KosModel>> fetchOwnerKos(String ownerId) async {
    try {
      final rows = _fetchOwnerRowsOverride != null
          ? await _fetchOwnerRowsOverride(ownerId)
          : List<Map<String, dynamic>>.from(
              await _supabase
                  .from('kos')
                  .select()
                  .eq('owner_id', ownerId)
                  .order('created_at', ascending: false),
            );

      return rows.map(KosModel.fromJson).toList();
    } catch (e) {
      throw _mapError(
        e,
        fallbackMessage: 'Terjadi kesalahan saat memuat daftar kos milik Anda.',
      );
    }
  }

  /// Menambahkan kos baru milik [ownerId] ke Supabase.
  Future<KosModel> createKos({
    required String ownerId,
    required KosDraft draft,
  }) async {
    try {
      final row = _createKosRowOverride != null
          ? await _createKosRowOverride(ownerId, draft)
          : Map<String, dynamic>.from(
              await _supabase
                  .from('kos')
                  .insert(draft.toPayload(ownerId: ownerId))
                  .select()
                  .single(),
            );

      return KosModel.fromJson(row);
    } catch (e) {
      throw _mapError(
        e,
        fallbackMessage: 'Terjadi kesalahan saat menambahkan data kos.',
      );
    }
  }

  /// Memperbarui data kos [kosId]; melempar error akses ditolak bila 0 baris berubah (RLS).
  Future<KosModel> updateKos({
    required String kosId,
    required KosDraft draft,
  }) async {
    try {
      final rows = _updateKosRowsOverride != null
          ? await _updateKosRowsOverride(kosId, draft)
          : List<Map<String, dynamic>>.from(
              await _supabase
                  .from('kos')
                  .update(draft.toPayload(updatedAt: DateTime.now().toUtc()))
                  .eq('id', kosId)
                  .select(),
            );

      if (rows.isEmpty) {
        throw const KosRepositoryException(
          'Akses ditolak. Anda hanya dapat mengubah kos milik Anda sendiri.',
          isUnauthorized: true,
        );
      }

      return KosModel.fromJson(rows.first);
    } catch (e) {
      throw _mapError(
        e,
        fallbackMessage: 'Terjadi kesalahan saat memperbarui data kos.',
      );
    }
  }

  /// Memperbarui cepat jumlah kamar kosong pada kos [kosId] (`availableRooms >= 0`);
  /// melempar [KosRepositoryException] bila jumlah `< 0` atau 0 baris berubah (RLS).
  Future<KosModel> updateAvailableRooms({
    required String kosId,
    required int availableRooms,
  }) async {
    if (availableRooms < 0) {
      throw const KosRepositoryException(
        'Jumlah kamar kosong tidak boleh negatif (minimal 0).',
      );
    }

    try {
      final rows = _updateAvailableRoomsRowsOverride != null
          ? await _updateAvailableRoomsRowsOverride(kosId, availableRooms)
          : List<Map<String, dynamic>>.from(
              await _supabase
                  .from('kos')
                  .update(<String, dynamic>{
                    'available_rooms': availableRooms,
                    'updated_at': DateTime.now().toUtc().toIso8601String(),
                  })
                  .eq('id', kosId)
                  .select(),
            );

      if (rows.isEmpty) {
        throw const KosRepositoryException(
          'Akses ditolak. Anda hanya dapat mengubah kos milik Anda sendiri.',
          isUnauthorized: true,
        );
      }

      return KosModel.fromJson(rows.first);
    } catch (e) {
      throw _mapError(
        e,
        fallbackMessage:
            'Terjadi kesalahan saat memperbarui ketersediaan kamar.',
      );
    }
  }

  /// Menghapus permanen kos [kosId]; melempar error akses ditolak bila 0 baris terhapus (RLS).
  Future<void> deleteKos(String kosId) async {
    try {
      final rows = _deleteKosRowsOverride != null
          ? await _deleteKosRowsOverride(kosId)
          : List<Map<String, dynamic>>.from(
              await _supabase
                  .from('kos')
                  .delete()
                  .eq('id', kosId)
                  .select('id'),
            );

      if (rows.isEmpty) {
        throw const KosRepositoryException(
          'Akses ditolak. Anda hanya dapat menghapus kos milik Anda sendiri.',
          isUnauthorized: true,
        );
      }
    } catch (e) {
      throw _mapError(
        e,
        fallbackMessage: 'Terjadi kesalahan saat menghapus data kos.',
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

  static KosRepositoryException _mapError(
    Object error, {
    required String fallbackMessage,
  }) {
    if (error is KosRepositoryException) {
      return error;
    }

    if (error is PostgrestException) {
      final msgLower = error.message.toLowerCase();
      if (error.code == '42501' ||
          msgLower.contains('row-level security') ||
          msgLower.contains('permission denied')) {
        return KosRepositoryException(
          'Akses ditolak: ${error.message}',
          isUnauthorized: true,
        );
      }
      return KosRepositoryException('Gagal memuat/menyimpan data kos: ${error.message}');
    }

    if (_looksLikeConnectionError(error)) {
      return const KosRepositoryException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        isConnectionError: true,
      );
    }

    return KosRepositoryException(fallbackMessage);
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
