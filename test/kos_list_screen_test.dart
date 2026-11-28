import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _sampleRow({
  required String id,
  required String name,
  required String area,
  required int pricePerMonth,
  required String genderType,
  required int availableRooms,
  List<String> facilities = const <String>['WiFi', 'Parkir'],
}) {
  return <String, dynamic>{
    'id': id,
    'owner_id': 'owner-1',
    'name': name,
    'area': area,
    'address': 'Jl. Contoh No. 1',
    'price_per_month': pricePerMonth,
    'gender_type': genderType,
    'available_rooms': availableRooms,
    'facilities': facilities,
    'contact_whatsapp': '081234567890',
    'description': 'Kos nyaman dekat kampus.',
    'created_at': '2026-11-28T08:00:00Z',
    'updated_at': '2026-11-28T08:00:00Z',
  };
}

Widget _wrapWithProvider(KosListProvider provider, {String? configError}) {
  return ChangeNotifierProvider<KosListProvider>.value(
    value: provider,
    child: MaterialApp(
      home: KosListScreen(configError: configError),
    ),
  );
}

void main() {
  group('KosListProvider', () {
    test('loadKos mengisi items dan hasLoaded saat data tersedia (US01-AC1)', () async {
      final provider = KosListProvider(
        repository: KosRepository(
          fetchPublicRowsOverride: () async => <Map<String, dynamic>>[
            _sampleRow(
              id: 'kos-1',
              name: 'Kos Melati Putra',
              area: 'Kampus Tengah',
              pricePerMonth: 550000,
              genderType: 'Putra',
              availableRooms: 3,
            ),
          ],
        ),
      );

      await provider.loadKos();

      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isTrue);
      expect(provider.errorMessage, isNull);
      expect(provider.isEmpty, isFalse);
      expect(provider.items.length, 1);
      expect(provider.items.first.name, 'Kos Melati Putra');
    });

    test('loadKos menandai isEmpty saat daftar kos kosong (US01-AC2)', () async {
      final provider = KosListProvider(
        repository: KosRepository(
          fetchPublicRowsOverride: () async => <Map<String, dynamic>>[],
        ),
      );

      await provider.loadKos();

      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isTrue);
      expect(provider.errorMessage, isNull);
      expect(provider.items, isEmpty);
      expect(provider.isEmpty, isTrue);
    });

    test('loadKos menyimpan errorMessage saat koneksi gagal (US01-AC3)', () async {
      final provider = KosListProvider(
        repository: KosRepository(
          fetchPublicRowsOverride: () async {
            throw const KosRepositoryException(
              'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
              isConnectionError: true,
            );
          },
        ),
      );

      await provider.loadKos();

      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isTrue);
      expect(provider.errorMessage, contains('Tidak dapat terhubung'));
      expect(provider.isEmpty, isFalse);
    });
  });

  group('KosListScreen', () {
    testWidgets(
      'menampilkan kartu kos tanpa foto serta label Penuh saat kamar 0 (US01-AC1)',
      (tester) async {
        final provider = KosListProvider(
          repository: KosRepository(
            fetchPublicRowsOverride: () async => <Map<String, dynamic>>[
              _sampleRow(
                id: 'kos-1',
                name: 'Kos Melati Putra',
                area: 'Kampus Tengah',
                pricePerMonth: 550000,
                genderType: 'Putra',
                availableRooms: 3,
                facilities: const <String>['WiFi', 'Parkir'],
              ),
              _sampleRow(
                id: 'kos-2',
                name: 'Kos Nusantara Residence',
                area: 'Penarukan',
                pricePerMonth: 1200000,
                genderType: 'Campur',
                availableRooms: 0,
                facilities: const <String>['WiFi', 'AC'],
              ),
            ],
          ),
        );

        await tester.pumpWidget(_wrapWithProvider(provider));
        await tester.pumpAndSettle();

        expect(find.byType(Image), findsNothing);
        expect(find.text('Kos Melati Putra'), findsOneWidget);
        expect(find.text('Kampus Tengah'), findsOneWidget);
        expect(find.text('Putra'), findsOneWidget);
        expect(find.text('Rp 550.000 / bulan'), findsOneWidget);
        expect(find.text('3 kamar tersedia'), findsOneWidget);

        expect(find.text('Kos Nusantara Residence'), findsOneWidget);
        expect(find.text('Penarukan'), findsOneWidget);
        expect(find.text('Campur'), findsOneWidget);
        expect(find.text('Rp 1.200.000 / bulan'), findsOneWidget);
        expect(find.text('Penuh'), findsOneWidget);
      },
    );

    testWidgets('menampilkan pesan kosong saat data kos kosong (US01-AC2)', (
      tester,
    ) async {
      final provider = KosListProvider(
        repository: KosRepository(
          fetchPublicRowsOverride: () async => <Map<String, dynamic>>[],
        ),
      );

      await tester.pumpWidget(_wrapWithProvider(provider));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada data kos'), findsOneWidget);
      expect(find.text('Muat Ulang'), findsOneWidget);
    });

    testWidgets(
      'menampilkan pesan gagal koneksi dan tombol Coba Lagi yang memulihkan data (US01-AC3)',
      (tester) async {
        var shouldFail = true;
        final provider = KosListProvider(
          repository: KosRepository(
            fetchPublicRowsOverride: () async {
              if (shouldFail) {
                throw const KosRepositoryException(
                  'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
                  isConnectionError: true,
                );
              }
              return <Map<String, dynamic>>[
                _sampleRow(
                  id: 'kos-1',
                  name: 'Kos Harmoni',
                  area: 'Banyuasri',
                  pricePerMonth: 700000,
                  genderType: 'Putra',
                  availableRooms: 5,
                ),
              ];
            },
          ),
        );

        await tester.pumpWidget(_wrapWithProvider(provider));
        await tester.pumpAndSettle();

        expect(find.text('Gagal Memuat Data'), findsOneWidget);
        expect(
          find.text(
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
          ),
          findsOneWidget,
        );
        expect(find.text('Coba Lagi'), findsOneWidget);

        shouldFail = false;
        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(find.text('Kos Harmoni'), findsOneWidget);
        expect(find.text('Rp 700.000 / bulan'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan indikator loading saat data sedang diambil',
      (tester) async {
        final completer = Completer<List<Map<String, dynamic>>>();
        final provider = KosListProvider(
          repository: KosRepository(
            fetchPublicRowsOverride: () => completer.future,
          ),
        );

        await tester.pumpWidget(_wrapWithProvider(provider));
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Memuat daftar kos...'), findsOneWidget);

        completer.complete(<Map<String, dynamic>>[]);
        await tester.pumpAndSettle();

        expect(find.text('Belum ada data kos'), findsOneWidget);
      },
    );
  });
}
