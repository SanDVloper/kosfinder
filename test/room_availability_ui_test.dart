import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _sampleKosRow({
  required String id,
  required String name,
  required int availableRooms,
}) {
  return <String, dynamic>{
    'id': id,
    'owner_id': 'owner-a',
    'name': name,
    'area': 'Kampus Tengah',
    'address': 'Jl. Udayana No. 12',
    'price_per_month': 650000,
    'gender_type': 'Putra',
    'available_rooms': availableRooms,
    'facilities': const <String>['WiFi', 'Parkir'],
    'contact_whatsapp': '081234567801',
    'description': 'Dekat gerbang utama.',
    'created_at': '2026-11-28T08:00:00Z',
    'updated_at': '2026-11-28T08:00:00Z',
  };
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

Widget _wrapApp({
  required Widget home,
  required AuthProvider authProvider,
  required OwnerKosProvider ownerKosProvider,
  required KosListProvider kosListProvider,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
      ChangeNotifierProvider<OwnerKosProvider>.value(value: ownerKosProvider),
      ChangeNotifierProvider<KosListProvider>.value(value: kosListProvider),
    ],
    child: MaterialApp(home: home),
  );
}

void main() {
  group('T16 Kontrol Ketersediaan Kamar UI', () {
    testWidgets(
      'kurangi kamar ke 0 menonaktifkan tombol - dan menyinkronkan badge Penuh di KosListScreen (US01-AC1, US06-AC1, US06-AC2)',
      (tester) async {
        final store = <Map<String, dynamic>>[
          _sampleKosRow(
            id: 'kos-1',
            name: 'Kos Melati Putra',
            availableRooms: 1,
          ),
        ];
        final updateCalls = <int>[];

        final repository = KosRepository(
          fetchPublicRowsOverride: () async =>
              List<Map<String, dynamic>>.from(store),
          fetchOwnerRowsOverride: (ownerId) async =>
              store.where((row) => row['owner_id'] == ownerId).toList(),
          updateAvailableRoomsRowsOverride: (kosId, availableRooms) async {
            updateCalls.add(availableRooms);
            final index = store.indexWhere((row) => row['id'] == kosId);
            if (index == -1) return const <Map<String, dynamic>>[];
            store[index] = <String, dynamic>{
              ...store[index],
              'available_rooms': availableRooms,
            };
            return <Map<String, dynamic>>[store[index]];
          },
        );

        final authProvider = _loggedInAuthProvider();
        final ownerKosProvider = OwnerKosProvider(repository: repository);
        final kosListProvider = KosListProvider(repository: repository);

        await tester.pumpWidget(
          _wrapApp(
            home: const KosListScreen(),
            authProvider: authProvider,
            ownerKosProvider: ownerKosProvider,
            kosListProvider: kosListProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byKey(const Key('kos_room_badge_kos-1')),
            matching: find.text('1 kamar tersedia'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('owner_access_button')));
        await tester.pumpAndSettle();

        expect(find.text('Kelola Kos'), findsOneWidget);
        expect(
          tester.widget<Text>(find.byKey(const Key('room_count_kos-1'))).data,
          '1',
        );

        await tester.tap(find.byKey(const Key('decrease_rooms_kos-1')));
        await tester.pumpAndSettle();

        expect(updateCalls, [0]);
        expect(
          tester.widget<Text>(find.byKey(const Key('room_count_kos-1'))).data,
          '0',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('owner_room_badge_kos-1')),
            matching: find.text('Penuh'),
          ),
          findsOneWidget,
        );
        expect(
          find.text('Kamar "Kos Melati Putra" diperbarui: Penuh (0 kamar).'),
          findsOneWidget,
        );

        final decreaseButton = tester.widget<IconButton>(
          find.byKey(const Key('decrease_rooms_kos-1')),
        );
        expect(decreaseButton.onPressed, isNull);

        await tester.tap(find.byKey(const Key('decrease_rooms_kos-1')));
        await tester.pump();
        expect(updateCalls, [0]);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.text('KosFinder'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byKey(const Key('kos_room_badge_kos-1')),
            matching: find.text('Penuh'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'tambah kamar dari 0 ke 1 mengaktifkan kembali tombol - dan menyinkronkan daftar publik (US01-AC1, US06-AC1)',
      (tester) async {
        final store = <Map<String, dynamic>>[
          _sampleKosRow(
            id: 'kos-1',
            name: 'Kos Melati Putra',
            availableRooms: 0,
          ),
        ];

        final repository = KosRepository(
          fetchPublicRowsOverride: () async =>
              List<Map<String, dynamic>>.from(store),
          fetchOwnerRowsOverride: (ownerId) async =>
              store.where((row) => row['owner_id'] == ownerId).toList(),
          updateAvailableRoomsRowsOverride: (kosId, availableRooms) async {
            final index = store.indexWhere((row) => row['id'] == kosId);
            if (index == -1) return const <Map<String, dynamic>>[];
            store[index] = <String, dynamic>{
              ...store[index],
              'available_rooms': availableRooms,
            };
            return <Map<String, dynamic>>[store[index]];
          },
        );

        final authProvider = _loggedInAuthProvider();
        final ownerKosProvider = OwnerKosProvider(repository: repository);
        final kosListProvider = KosListProvider(repository: repository);
        await kosListProvider.loadKos();

        await tester.pumpWidget(
          _wrapApp(
            home: const OwnerDashboardScreen(),
            authProvider: authProvider,
            ownerKosProvider: ownerKosProvider,
            kosListProvider: kosListProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('decrease_rooms_kos-1')))
              .onPressed,
          isNull,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('owner_room_badge_kos-1')),
            matching: find.text('Penuh'),
          ),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const Key('increase_rooms_kos-1')));
        await tester.pumpAndSettle();

        expect(
          tester.widget<Text>(find.byKey(const Key('room_count_kos-1'))).data,
          '1',
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('owner_room_badge_kos-1')),
            matching: find.text('1 kamar tersedia'),
          ),
          findsOneWidget,
        );
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('decrease_rooms_kos-1')))
              .onPressed,
          isNotNull,
        );
        expect(kosListProvider.items.single.availableRooms, 1);
        expect(kosListProvider.items.single.isFull, isFalse);
      },
    );

    testWidgets(
      'saat pembaruan kamar ditolak/gagal menampilkan pesan error dan menjaga jumlah kamar (US06-AC2)',
      (tester) async {
        final store = <Map<String, dynamic>>[
          _sampleKosRow(
            id: 'kos-1',
            name: 'Kos Melati Putra',
            availableRooms: 2,
          ),
        ];

        final repository = KosRepository(
          fetchPublicRowsOverride: () async =>
              List<Map<String, dynamic>>.from(store),
          fetchOwnerRowsOverride: (ownerId) async =>
              store.where((row) => row['owner_id'] == ownerId).toList(),
          updateAvailableRoomsRowsOverride: (_, _) async =>
              const <Map<String, dynamic>>[],
        );

        final authProvider = _loggedInAuthProvider();
        final ownerKosProvider = OwnerKosProvider(repository: repository);
        final kosListProvider = KosListProvider(repository: repository);

        await tester.pumpWidget(
          _wrapApp(
            home: const OwnerDashboardScreen(),
            authProvider: authProvider,
            ownerKosProvider: ownerKosProvider,
            kosListProvider: kosListProvider,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('decrease_rooms_kos-1')));
        await tester.pumpAndSettle();

        expect(
          tester.widget<Text>(find.byKey(const Key('room_count_kos-1'))).data,
          '2',
        );
        expect(
          find.text(
            'Akses ditolak. Anda hanya dapat mengubah kos milik Anda sendiri.',
          ),
          findsWidgets,
        );
      },
    );
  });
}
