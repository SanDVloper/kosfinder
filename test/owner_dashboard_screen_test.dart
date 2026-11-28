import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _ownerRow({
  required String id,
  required String name,
  required int pricePerMonth,
  required int availableRooms,
}) {
  return <String, dynamic>{
    'id': id,
    'owner_id': 'owner-a',
    'name': name,
    'area': 'Kampus Tengah',
    'address': 'Jl. Udayana No. 12',
    'price_per_month': pricePerMonth,
    'gender_type': 'Putra',
    'available_rooms': availableRooms,
    'facilities': const <String>['WiFi', 'Parkir'],
    'contact_whatsapp': '081234567801',
    'description': null,
    'created_at': '2026-11-28T08:00:00Z',
    'updated_at': '2026-11-28T08:00:00Z',
  };
}

Widget _wrapDashboard({
  required AuthProvider authProvider,
  required OwnerKosProvider ownerKosProvider,
  VoidCallback? onAddKos,
  ValueChanged<KosModel>? onEditKos,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<OwnerKosProvider>.value(value: ownerKosProvider),
    ],
    child: MaterialApp(
      home: OwnerDashboardScreen(
        onAddKos: onAddKos,
        onEditKos: onEditKos,
      ),
    ),
  );
}

AuthProvider _loggedInAuthProvider() {
  return AuthProvider(
    repository: AuthRepository(
      currentUserIdOverride: () => 'owner-a',
      fetchProfileOverride: () async => const OwnerProfile(
        id: 'owner-a',
        fullName: 'Budi Santoso',
        whatsapp: '081234567801',
      ),
    ),
  );
}

void main() {
  group('OwnerDashboardScreen', () {
    testWidgets(
      'menampilkan > 1 kos milik pemilik login tanpa foto dan status Penuh saat kamar 0 (US05-AC1, US06-AC1)',
      (tester) async {
        String? requestedOwnerId;
        final ownerKosProvider = OwnerKosProvider(
          repository: KosRepository(
            fetchOwnerRowsOverride: (ownerId) async {
              requestedOwnerId = ownerId;
              return <Map<String, dynamic>>[
                _ownerRow(
                  id: 'kos-1',
                  name: 'Kos Melati Putra',
                  pricePerMonth: 550000,
                  availableRooms: 3,
                ),
                _ownerRow(
                  id: 'kos-2',
                  name: 'Kos Harmoni',
                  pricePerMonth: 700000,
                  availableRooms: 0,
                ),
              ];
            },
          ),
        );

        await tester.pumpWidget(
          _wrapDashboard(
            authProvider: _loggedInAuthProvider(),
            ownerKosProvider: ownerKosProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(requestedOwnerId, 'owner-a');
        expect(find.byType(Image), findsNothing);
        expect(find.text('Halo, Budi Santoso'), findsOneWidget);
        expect(find.text('2 kos'), findsOneWidget);
        expect(find.text('Kos Melati Putra'), findsOneWidget);
        expect(find.text('Rp 550.000 / bulan'), findsOneWidget);
        expect(find.text('3 kamar tersedia'), findsOneWidget);
        expect(find.text('Kos Harmoni'), findsOneWidget);
        expect(find.text('Rp 700.000 / bulan'), findsOneWidget);
        expect(find.text('Penuh'), findsOneWidget);
      },
    );

    testWidgets('menampilkan empty state saat pemilik belum memiliki kos', (
      tester,
    ) async {
      final ownerKosProvider = OwnerKosProvider(
        repository: KosRepository(
          fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[],
        ),
      );

      await tester.pumpWidget(
        _wrapDashboard(
          authProvider: _loggedInAuthProvider(),
          ownerKosProvider: ownerKosProvider,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum ada kos yang Anda kelola'), findsOneWidget);
      expect(find.text('0 kos'), findsOneWidget);
    });

    testWidgets(
      'menampilkan error state dan tombol Coba Lagi yang memulihkan daftar kos',
      (tester) async {
        var shouldFail = true;
        final ownerKosProvider = OwnerKosProvider(
          repository: KosRepository(
            fetchOwnerRowsOverride: (_) async {
              if (shouldFail) {
                throw const KosRepositoryException(
                  'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
                  isConnectionError: true,
                );
              }
              return <Map<String, dynamic>>[
                _ownerRow(
                  id: 'kos-1',
                  name: 'Kos Melati Putra',
                  pricePerMonth: 550000,
                  availableRooms: 3,
                ),
              ];
            },
          ),
        );

        await tester.pumpWidget(
          _wrapDashboard(
            authProvider: _loggedInAuthProvider(),
            ownerKosProvider: ownerKosProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Gagal Memuat Data'), findsOneWidget);
        expect(find.text('Coba Lagi'), findsOneWidget);

        shouldFail = false;
        await tester.tap(find.text('Coba Lagi'));
        await tester.pumpAndSettle();

        expect(find.text('Kos Melati Putra'), findsOneWidget);
      },
    );

    testWidgets('menampilkan loading indicator saat data kos pemilik dimuat', (
      tester,
    ) async {
      final completer = Completer<List<Map<String, dynamic>>>();
      final ownerKosProvider = OwnerKosProvider(
        repository: KosRepository(
          fetchOwnerRowsOverride: (_) => completer.future,
        ),
      );

      await tester.pumpWidget(
        _wrapDashboard(
          authProvider: _loggedInAuthProvider(),
          ownerKosProvider: ownerKosProvider,
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Memuat daftar kos Anda...'), findsOneWidget);

      completer.complete(<Map<String, dynamic>>[]);
      await tester.pumpAndSettle();

      expect(find.text('Belum ada kos yang Anda kelola'), findsOneWidget);
    });

    testWidgets(
      'tombol Tambah Kos dan tombol Ubah memicu callback navigasi masing-masing',
      (tester) async {
        var addTapped = false;
        KosModel? editedKos;
        final ownerKosProvider = OwnerKosProvider(
          repository: KosRepository(
            fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[
              _ownerRow(
                id: 'kos-1',
                name: 'Kos Melati Putra',
                pricePerMonth: 550000,
                availableRooms: 3,
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          _wrapDashboard(
            authProvider: _loggedInAuthProvider(),
            ownerKosProvider: ownerKosProvider,
            onAddKos: () => addTapped = true,
            onEditKos: (kos) => editedKos = kos,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_kos_fab')));
        await tester.pump();
        expect(addTapped, isTrue);

        await tester.tap(find.byKey(const Key('edit_kos_kos-1')));
        await tester.pump();
        expect(editedKos?.id, 'kos-1');
        expect(editedKos?.name, 'Kos Melati Putra');
      },
    );
  });
}
