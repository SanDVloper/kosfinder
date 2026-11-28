import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _sampleRow({
  required String id,
  String ownerId = 'owner-a',
  String name = 'Kos Melati Putra',
  int pricePerMonth = 550000,
  int availableRooms = 3,
}) {
  return <String, dynamic>{
    'id': id,
    'owner_id': ownerId,
    'name': name,
    'area': 'Kampus Tengah',
    'address': 'Jl. Udayana No. 12',
    'price_per_month': pricePerMonth,
    'gender_type': 'Putra',
    'available_rooms': availableRooms,
    'facilities': const <String>['WiFi', 'Parkir'],
    'contact_whatsapp': '081234567801',
    'description': 'Dekat kampus.',
    'created_at': '2026-11-28T08:00:00Z',
    'updated_at': '2026-11-28T08:00:00Z',
  };
}

KosDraft _sampleDraft({
  String name = 'Kos Melati Putra',
  int pricePerMonth = 550000,
  int availableRooms = 3,
}) {
  return KosDraft(
    name: name,
    area: 'Kampus Tengah',
    address: 'Jl. Udayana No. 12',
    pricePerMonth: pricePerMonth,
    genderType: 'Putra',
    availableRooms: availableRooms,
    facilities: const <String>['WiFi', 'Parkir'],
    contactWhatsapp: '081234567801',
    description: 'Dekat kampus.',
  );
}

void main() {
  group('KosRepository CRUD pemilik', () {
    test('fetchOwnerKos mengembalikan banyak kos milik pemilik dan menangani error koneksi', () async {
      final repo = KosRepository(
        fetchOwnerRowsOverride: (ownerId) async => <Map<String, dynamic>>[
          _sampleRow(id: 'kos-1', ownerId: ownerId),
          _sampleRow(id: 'kos-2', ownerId: ownerId, name: 'Kos Harmoni'),
        ],
      );

      final items = await repo.fetchOwnerKos('owner-a');
      expect(items.length, 2);
      expect(items.last.name, 'Kos Harmoni');

      final offlineRepo = KosRepository(
        fetchOwnerRowsOverride: (_) async {
          throw Exception('SocketException: Failed host lookup');
        },
      );

      await expectLater(
        offlineRepo.fetchOwnerKos('owner-a'),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.isConnectionError, 'isConnectionError', isTrue),
        ),
      );
    });

    test('createKos membuat kos baru serta menangani offline (US05-AC3) dan RLS 42501', () async {
      final repo = KosRepository(
        createKosRowOverride: (ownerId, draft) async =>
            _sampleRow(id: 'kos-baru', ownerId: ownerId, name: draft.name),
      );

      final created = await repo.createKos(
        ownerId: 'owner-a',
        draft: _sampleDraft(name: 'Kos Baru'),
      );
      expect(created.id, 'kos-baru');
      expect(created.ownerId, 'owner-a');

      final offlineRepo = KosRepository(
        createKosRowOverride: (_, _) async {
          throw Exception('ClientException: Connection closed');
        },
      );
      await expectLater(
        offlineRepo.createKos(ownerId: 'owner-a', draft: _sampleDraft()),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.isConnectionError, 'isConnectionError', isTrue),
        ),
      );

      final rlsRepo = KosRepository(
        createKosRowOverride: (_, _) async {
          throw const PostgrestException(
            message: 'new row violates row-level security policy',
            code: '42501',
          );
        },
      );
      await expectLater(
        rlsRepo.createKos(ownerId: 'owner-a', draft: _sampleDraft()),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue),
        ),
      );
    });

    test('updateKos memperbarui kamar jadi 0 (US06-AC1) dan menolak jika 0 baris berubah (US06-AC3)', () async {
      final repo = KosRepository(
        updateKosRowsOverride: (kosId, draft) async => <Map<String, dynamic>>[
          _sampleRow(
            id: kosId,
            pricePerMonth: draft.pricePerMonth,
            availableRooms: draft.availableRooms,
          ),
        ],
      );

      final updated = await repo.updateKos(
        kosId: 'kos-1',
        draft: _sampleDraft(pricePerMonth: 600000, availableRooms: 0),
      );
      expect(updated.pricePerMonth, 600000);
      expect(updated.isFull, isTrue);

      final unauthorizedRepo = KosRepository(
        updateKosRowsOverride: (_, _) async => <Map<String, dynamic>>[],
      );
      await expectLater(
        unauthorizedRepo.updateKos(kosId: 'kos-milik-b', draft: _sampleDraft()),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
              .having((e) => e.message, 'message', contains('Akses ditolak')),
        ),
      );
    });

    test('deleteKos berhasil saat 1 baris terhapus (US07-AC1) dan menolak jika 0 baris (US07-AC3)', () async {
      final repo = KosRepository(
        deleteKosRowsOverride: (kosId) async => <Map<String, dynamic>>[
          <String, dynamic>{'id': kosId},
        ],
      );
      await repo.deleteKos('kos-1');

      final unauthorizedRepo = KosRepository(
        deleteKosRowsOverride: (_) async => <Map<String, dynamic>>[],
      );
      await expectLater(
        unauthorizedRepo.deleteKos('kos-milik-b'),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)
              .having((e) => e.message, 'message', contains('Akses ditolak')),
        ),
      );
    });
  });

  group('OwnerKosProvider', () {
    test('loadOwnerKos memuat banyak kos dan status kosong', () async {
      final provider = OwnerKosProvider(
        repository: KosRepository(
          fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[
            _sampleRow(id: 'kos-1'),
            _sampleRow(id: 'kos-2', name: 'Kos Anggrek'),
          ],
        ),
      );

      await provider.loadOwnerKos('owner-a');
      expect(provider.hasLoaded, isTrue);
      expect(provider.isEmpty, isFalse);
      expect(provider.items.length, 2);

      final emptyProvider = OwnerKosProvider(
        repository: KosRepository(
          fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[],
        ),
      );
      await emptyProvider.loadOwnerKos('owner-a');
      expect(emptyProvider.isEmpty, isTrue);
    });

    test('createKos menambah > 1 kos dan error offline tidak merusak daftar (US05-AC1, US05-AC3)', () async {
      var fail = false;
      var counter = 0;
      final provider = OwnerKosProvider(
        repository: KosRepository(
          createKosRowOverride: (ownerId, draft) async {
            if (fail) {
              throw const KosRepositoryException(
                'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
                isConnectionError: true,
              );
            }
            counter++;
            return _sampleRow(
              id: 'kos-$counter',
              ownerId: ownerId,
              name: draft.name,
            );
          },
        ),
      );

      final first = await provider.createKos(
        ownerId: 'owner-a',
        draft: _sampleDraft(name: 'Kos Satu'),
      );
      final second = await provider.createKos(
        ownerId: 'owner-a',
        draft: _sampleDraft(name: 'Kos Dua'),
      );
      expect(first, isNotNull);
      expect(second, isNotNull);
      expect(provider.items.length, 2);

      fail = true;
      final failed = await provider.createKos(
        ownerId: 'owner-a',
        draft: _sampleDraft(name: 'Kos Tiga'),
      );
      expect(failed, isNull);
      expect(provider.errorMessage, contains('Tidak dapat terhubung'));
      expect(provider.items.length, 2);
    });

    test('updateKos memperbarui item dan memunculkan pesan akses ditolak saat RLS menolak (US06-AC1, US06-AC3)', () async {
      var rejectRls = false;
      final provider = OwnerKosProvider(
        repository: KosRepository(
          fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[
            _sampleRow(id: 'kos-1', availableRooms: 2),
          ],
          updateKosRowsOverride: (kosId, draft) async {
            if (rejectRls) return <Map<String, dynamic>>[];
            return <Map<String, dynamic>>[
              _sampleRow(
                id: kosId,
                pricePerMonth: draft.pricePerMonth,
                availableRooms: draft.availableRooms,
              ),
            ];
          },
        ),
      );

      await provider.loadOwnerKos('owner-a');
      final updated = await provider.updateKos(
        kosId: 'kos-1',
        draft: _sampleDraft(pricePerMonth: 650000, availableRooms: 0),
      );
      expect(updated?.isFull, isTrue);
      expect(provider.items.first.pricePerMonth, 650000);

      rejectRls = true;
      final rejected = await provider.updateKos(
        kosId: 'kos-orang-lain',
        draft: _sampleDraft(),
      );
      expect(rejected, isNull);
      expect(provider.errorMessage, contains('Akses ditolak'));
    });

    test('deleteKos menghapus item saat berhasil dan mempertahankan daftar saat RLS menolak (US07-AC1, US07-AC3)', () async {
      var rejectRls = false;
      final provider = OwnerKosProvider(
        repository: KosRepository(
          fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[
            _sampleRow(id: 'kos-1'),
            _sampleRow(id: 'kos-2', name: 'Kos Dua'),
          ],
          deleteKosRowsOverride: (kosId) async {
            if (rejectRls) return <Map<String, dynamic>>[];
            return <Map<String, dynamic>>[
              <String, dynamic>{'id': kosId},
            ];
          },
        ),
      );

      await provider.loadOwnerKos('owner-a');
      expect(await provider.deleteKos('kos-1'), isTrue);
      expect(provider.items.map((e) => e.id), <String>['kos-2']);

      rejectRls = true;
      expect(await provider.deleteKos('kos-orang-lain'), isFalse);
      expect(provider.items.map((e) => e.id), <String>['kos-2']);
      expect(provider.errorMessage, contains('Akses ditolak'));
    });
  });
}
