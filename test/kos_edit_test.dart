import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _row({
  String id = 'kos-1',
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

AuthProvider _authProvider() {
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
  group('KosFormScreen mode Ubah Kos', () {
    testWidgets(
      'prefill data kos, ubah harga & kamar jadi 0 memperbarui dashboard dan daftar publik (US06-AC1)',
      (tester) async {
        final storedRows = <Map<String, dynamic>>[
          _row(id: 'kos-1', pricePerMonth: 550000, availableRooms: 3),
        ];

        final repo = KosRepository(
          fetchPublicRowsOverride: () async =>
              List<Map<String, dynamic>>.from(storedRows),
          fetchOwnerRowsOverride: (_) async =>
              List<Map<String, dynamic>>.from(storedRows),
          updateKosRowsOverride: (kosId, draft) async {
            final updated = _row(
              id: kosId,
              name: draft.name,
              pricePerMonth: draft.pricePerMonth,
              availableRooms: draft.availableRooms,
            );
            storedRows[0] = updated;
            return <Map<String, dynamic>>[updated];
          },
        );

        final ownerKosProvider = OwnerKosProvider(repository: repo);
        final kosListProvider = KosListProvider(repository: repo);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(
                value: _authProvider(),
              ),
              ChangeNotifierProvider<OwnerKosProvider>.value(
                value: ownerKosProvider,
              ),
              ChangeNotifierProvider<KosListProvider>.value(
                value: kosListProvider,
              ),
            ],
            child: const MaterialApp(home: OwnerDashboardScreen()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('edit_kos_kos-1')));
        await tester.pumpAndSettle();

        expect(find.text('Ubah Kos'), findsOneWidget);
        expect(find.text('Kos Melati Putra'), findsOneWidget);
        expect(find.text('550000'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('kos_price_field')),
          '625000',
        );
        await tester.enterText(find.byKey(const Key('kos_rooms_field')), '0');

        await tester.ensureVisible(find.byKey(const Key('kos_submit_button')));
        await tester.tap(find.byKey(const Key('kos_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Kelola Kos'), findsOneWidget);
        expect(find.text('Rp 625.000 / bulan'), findsOneWidget);
        expect(find.text('Penuh'), findsOneWidget);
        expect(kosListProvider.items.first.isFull, isTrue);
      },
    );

    testWidgets(
      'menolak harga <= 0 dan kamar < 0 saat ubah tanpa memanggil repository (US06-AC2)',
      (tester) async {
        var called = false;
        final kos = KosModel.fromJson(_row());
        final ownerKosProvider = OwnerKosProvider(
          repository: KosRepository(
            updateKosRowsOverride: (_, _) async {
              called = true;
              return <Map<String, dynamic>>[];
            },
          ),
        );

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(
                value: _authProvider(),
              ),
              ChangeNotifierProvider<OwnerKosProvider>.value(
                value: ownerKosProvider,
              ),
            ],
            child: MaterialApp(home: KosFormScreen(existingKos: kos)),
          ),
        );

        await tester.enterText(find.byKey(const Key('kos_price_field')), '0');
        await tester.enterText(find.byKey(const Key('kos_rooms_field')), '-2');

        await tester.ensureVisible(find.byKey(const Key('kos_submit_button')));
        await tester.tap(find.byKey(const Key('kos_submit_button')));
        await tester.pump();

        expect(called, isFalse);
        expect(find.text('Harga per bulan harus lebih dari 0.'), findsOneWidget);
        expect(
          find.text('Jumlah kamar tidak boleh kurang dari 0.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'menampilkan pesan akses ditolak saat RLS menolak perubahan kos milik orang lain (US06-AC3)',
      (tester) async {
        final foreignKos = KosModel.fromJson(
          _row(id: 'kos-milik-b', ownerId: 'owner-b', name: 'Kos Milik B'),
        );
        final ownerKosProvider = OwnerKosProvider(
          repository: KosRepository(
            fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[
              _row(id: 'kos-1', ownerId: 'owner-a', name: 'Kos Milik A'),
            ],
            updateKosRowsOverride: (_, _) async => <Map<String, dynamic>>[],
          ),
        );
        await ownerKosProvider.loadOwnerKos('owner-a');

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AuthProvider>.value(
                value: _authProvider(),
              ),
              ChangeNotifierProvider<OwnerKosProvider>.value(
                value: ownerKosProvider,
              ),
            ],
            child: MaterialApp(home: KosFormScreen(existingKos: foreignKos)),
          ),
        );

        await tester.ensureVisible(find.byKey(const Key('kos_submit_button')));
        await tester.tap(find.byKey(const Key('kos_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Ubah Kos'), findsOneWidget);
        expect(
          find.text(
            'Akses ditolak. Anda hanya dapat mengubah kos milik Anda sendiri.',
          ),
          findsOneWidget,
        );
        expect(ownerKosProvider.items.first.name, 'Kos Milik A');
      },
    );
  });
}
