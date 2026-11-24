import 'package:kosfinder/models/kos_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

  /// Membuat [KosRepository] dengan optional client atau override query untuk unit test.
  KosRepository({
    this._client,
    this._fetchPublicRowsOverride,
  });

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;

  /// Mengambil daftar seluruh kos publik diurutkan dari yang terbaru.
  Future<List<KosModel>> fetchPublicKos() async {
    try {
      final rows = _fetchPublicRowsOverride != null
          ? await _fetchPublicRowsOverride()
          : List<Map<String, dynamic>>.from(
              await _supabase
                  .from('kos')
                  .select()
                  .order('created_at', ascending: false),
            );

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
