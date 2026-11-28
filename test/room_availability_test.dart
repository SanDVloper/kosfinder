import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _sampleRow({
  required String id,
  String ownerId = 'owner-a',
  String name = 'Kos Melati Putra',
  int availableRooms = 3,
}) {
  return <String, dynamic>{
    'id': id,
    'owner_id': ownerId,
    'name': name,
    'area': 'Kampus Tengah',
    'address': 'Jl. Udayana No. 12',
    'price_per_month': 650000,
    'gender_type': 'Putra',
    'available_rooms': availableRooms,
    'facilities': const <String>['WiFi', 'Parkir'],
    'contact_whatsapp': '081234567801',
    'description': 'Dekat kampus.',
    'created_at': '2026-11-28T08:00:00Z',
    'updated_at': '2026-11-28T08:00:00Z',
  };
}

void main() {
  group('KosRepository.updateAvailableRooms (T15)', () {
    test(
      'memperbarui jumlah kamar ke 0 (isFull=true) dan nilai positif (US06-AC1)',
      () async {
        final repo = KosRepository(
          updateAvailableRoomsRowsOverride: (kosId, availableRooms) async =>
              <Map<String, dynamic>>[
            _sampleRow(id: kosId, availableRooms: availableRooms),
          ],
        );

        final fullKos = await repo.updateAvailableRooms(
          kosId: 'kos-1',
          availableRooms: 0,
        );
        expect(fullKos.id, 'kos-1');
        expect(fullKos.availableRooms, 0);
        expect(fullKos.isFull, isTrue);

        final availableKos = await repo.updateAvailableRooms(
          kosId: 'kos-1',
          availableRooms: 4,
        );
        expect(availableKos.availableRooms, 4);
        expect(availableKos.isFull, isFalse);
      },
    );

    test(
      'menolak jumlah kamar negatif (< 0) tanpa memanggil backend (US06-AC2)',
      () async {
        var backendCalled = false;
        final repo = KosRepository(
          updateAvailableRoomsRowsOverride: (kosId, availableRooms) async {
            backendCalled = true;
            return <Map<String, dynamic>>[
              _sampleRow(id: kosId, availableRooms: availableRooms),
            ];
          },
        );

        await expectLater(
          repo.updateAvailableRooms(kosId: 'kos-1', availableRooms: -1),
          throwsA(
            isA<KosRepositoryException>().having(
              (e) => e.message,
              'message',
              'Jumlah kamar kosong tidak boleh negatif (minimal 0).',
            ),
          ),
        );
        expect(backendCalled, isFalse);
      },
    );

    test(
      'mendeteksi penolakan RLS saat 0 baris berubah atau kode 42501 (US06-AC3)',
      () async {
        final zeroRowsRepo = KosRepository(
          updateAvailableRoomsRowsOverride: (_, _) async =>
              const <Map<String, dynamic>>[],
        );

        await expectLater(
          zeroRowsRepo.updateAvailableRooms(kosId: 'kos-b', availableRooms: 2),
          throwsA(
            isA<KosRepositoryException>().having(
              (e) => e.isUnauthorized,
              'isUnauthorized',
              isTrue,
            ),
          ),
        );

        final postgrestRlsRepo = KosRepository(
          updateAvailableRoomsRowsOverride: (_, _) async {
            throw const PostgrestException(
              message: 'permission denied for table kos',
              code: '42501',
            );
          },
        );

        await expectLater(
          postgrestRlsRepo.updateAvailableRooms(
            kosId: 'kos-b',
            availableRooms: 2,
          ),
          throwsA(
            isA<KosRepositoryException>().having(
              (e) => e.isUnauthorized,
              'isUnauthorized',
              isTrue,
            ),
          ),
        );
      },
    );

    test('memetakan gangguan jaringan menjadi isConnectionError = true', () async {
      final offlineRepo = KosRepository(
        updateAvailableRoomsRowsOverride: (_, _) async {
          throw Exception('SocketException: Failed host lookup');
        },
      );

      await expectLater(
        offlineRepo.updateAvailableRooms(kosId: 'kos-1', availableRooms: 1),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.isConnectionError,
            'isConnectionError',
            isTrue,
          ),
        ),
      );
    });
  });

  group('OwnerKosProvider.updateAvailableRooms (T15)', () {
    test(
      'memperbarui item spesifik menjadi 0 lalu 2 tanpa mengganggu item lain (US06-AC1)',
      () async {
        final store = <Map<String, dynamic>>[
          _sampleRow(id: 'kos-1', name: 'Kos Melati', availableRooms: 3),
          _sampleRow(id: 'kos-2', name: 'Kos Harmoni', availableRooms: 5),
        ];

        final provider = OwnerKosProvider(
          repository: KosRepository(
            fetchOwnerRowsOverride: (_) async =>
                List<Map<String, dynamic>>.from(store),
            updateAvailableRoomsRowsOverride: (kosId, availableRooms) async {
              final idx = store.indexWhere((row) => row['id'] == kosId);
              if (idx == -1) return const <Map<String, dynamic>>[];
              store[idx] = <String, dynamic>{
                ...store[idx],
                'available_rooms': availableRooms,
              };
              return <Map<String, dynamic>>[store[idx]];
            },
          ),
        );

        await provider.loadOwnerKos('owner-a');

        final updatedZero = await provider.updateAvailableRooms(
          kosId: 'kos-1',
          availableRooms: 0,
        );
        expect(updatedZero, isNotNull);
        expect(updatedZero!.availableRooms, 0);
        expect(updatedZero.isFull, isTrue);
        expect(provider.items[0].availableRooms, 0);
        expect(provider.items[0].isFull, isTrue);
        expect(provider.items[1].availableRooms, 5);
        expect(provider.errorMessage, isNull);
        expect(provider.isSubmitting, isFalse);

        final updatedPositive = await provider.updateAvailableRooms(
          kosId: 'kos-1',
          availableRooms: 2,
        );
        expect(updatedPositive, isNotNull);
        expect(updatedPositive!.availableRooms, 2);
        expect(updatedPositive.isFull, isFalse);
        expect(provider.items[0].availableRooms, 2);
        expect(provider.errorMessage, isNull);
        expect(provider.isSubmitting, isFalse);
      },
    );

    test(
      'menolak jumlah kamar < 0, mengisi errorMessage, dan tidak memanggil repository (US06-AC2)',
      () async {
        var backendCalled = false;
        final provider = OwnerKosProvider(
          repository: KosRepository(
            fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[
              _sampleRow(id: 'kos-1', availableRooms: 2),
            ],
            updateAvailableRoomsRowsOverride: (kosId, availableRooms) async {
              backendCalled = true;
              return <Map<String, dynamic>>[
                _sampleRow(id: kosId, availableRooms: availableRooms),
              ];
            },
          ),
        );

        await provider.loadOwnerKos('owner-a');

        final result = await provider.updateAvailableRooms(
          kosId: 'kos-1',
          availableRooms: -1,
        );
        expect(result, isNull);
        expect(backendCalled, isFalse);
        expect(
          provider.errorMessage,
          'Jumlah kamar kosong tidak boleh negatif (minimal 0).',
        );
        expect(provider.items.single.availableRooms, 2);
        expect(provider.isSubmitting, isFalse);
      },
    );

    test(
      'menangani penolakan RLS (0 baris berubah) dan menjaga state tetap utuh (US06-AC3)',
      () async {
        final provider = OwnerKosProvider(
          repository: KosRepository(
            fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[
              _sampleRow(id: 'kos-1', availableRooms: 3),
            ],
            updateAvailableRoomsRowsOverride: (_, _) async =>
                const <Map<String, dynamic>>[],
          ),
        );

        await provider.loadOwnerKos('owner-a');

        final result = await provider.updateAvailableRooms(
          kosId: 'kos-b',
          availableRooms: 0,
        );
        expect(result, isNull);
        expect(
          provider.errorMessage,
          'Akses ditolak. Anda hanya dapat mengubah kos milik Anda sendiri.',
        );
        expect(provider.items.single.availableRooms, 3);
        expect(provider.isSubmitting, isFalse);
      },
    );

    test('menangani error koneksi dan menjaga daftar tetap utuh', () async {
      final provider = OwnerKosProvider(
        repository: KosRepository(
          fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[
            _sampleRow(id: 'kos-1', availableRooms: 3),
          ],
          updateAvailableRoomsRowsOverride: (_, _) async {
            throw Exception('ClientException: Connection closed');
          },
        ),
      );

      await provider.loadOwnerKos('owner-a');

      final result = await provider.updateAvailableRooms(
        kosId: 'kos-1',
        availableRooms: 1,
      );
      expect(result, isNull);
      expect(provider.errorMessage, contains('koneksi'));
      expect(provider.items.single.availableRooms, 3);
      expect(provider.isSubmitting, isFalse);
    });
  });
}
