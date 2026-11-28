import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _sampleKosRow({
  required String id,
  required String name,
  String ownerId = 'owner-a',
}) {
  return <String, dynamic>{
    'id': id,
    'owner_id': ownerId,
    'name': name,
    'area': 'Kampus Tengah',
    'address': 'Jl. Udayana No. 12',
    'price_per_month': 850000,
    'gender_type': 'Putra',
    'available_rooms': 2,
    'facilities': const <String>['WiFi', 'Parkir'],
    'contact_whatsapp': '081234567801',
    'description': 'Dekat gerbang utama.',
    'created_at': '2026-11-28T08:00:00Z',
    'updated_at': '2026-11-28T08:00:00Z',
  };
}

AuthProvider _loggedInAuthProvider({String ownerId = 'owner-a'}) {
  return AuthProvider(
    repository: AuthRepository(
      currentUserIdOverride: () => ownerId,
      fetchProfileOverride: () async => OwnerProfile(
        id: ownerId,
        fullName: 'Budi Santoso',
        whatsapp: '081234567801',
      ),
    ),
  );
}

Widget _wrapDashboardWithPublicList({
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
    child: const MaterialApp(
      home: OwnerDashboardScreen(),
    ),
  );
}

void main() {
  group('T14 Hapus Kos Permanen', () {
    testWidgets(
      'konfirmasi Hapus menghapus kos dari dashboard dan menyinkronkan daftar publik (US07-AC1)',
      (tester) async {
        final store = <Map<String, dynamic>>[
          _sampleKosRow(id: 'kos-1', name: 'Kos Melati'),
          _sampleKosRow(id: 'kos-2', name: 'Kos Mawar'),
        ];
        final deletedIds = <String>[];

        final repository = KosRepository(
          fetchPublicRowsOverride: () async =>
              List<Map<String, dynamic>>.from(store),
          fetchOwnerRowsOverride: (ownerId) async =>
              store.where((row) => row['owner_id'] == ownerId).toList(),
          deleteKosRowsOverride: (kosId) async {
            deletedIds.add(kosId);
            final index = store.indexWhere((row) => row['id'] == kosId);
            if (index == -1) return const <Map<String, dynamic>>[];
            final removed = store.removeAt(index);
            return <Map<String, dynamic>>[removed];
          },
        );

        final authProvider = _loggedInAuthProvider();
        final ownerKosProvider = OwnerKosProvider(repository: repository);
        final kosListProvider = KosListProvider(repository: repository);
        await kosListProvider.loadKos();
        expect(kosListProvider.items.map((k) => k.id), ['kos-1', 'kos-2']);

        await tester.pumpWidget(
          _wrapDashboardWithPublicList(
            authProvider: authProvider,
            ownerKosProvider: ownerKosProvider,
            kosListProvider: kosListProvider,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Kos Melati'), findsOneWidget);
        expect(find.text('Kos Mawar'), findsOneWidget);

        await tester.tap(find.byKey(const Key('delete_kos_kos-1')));
        await tester.pumpAndSettle();

        expect(find.text('Hapus Kos Permanen?'), findsOneWidget);
        expect(find.byKey(const Key('cancel_delete_button')), findsOneWidget);
        expect(find.byKey(const Key('confirm_delete_button')), findsOneWidget);

        await tester.tap(find.byKey(const Key('confirm_delete_button')));
        await tester.pumpAndSettle();

        expect(deletedIds, ['kos-1']);
        expect(ownerKosProvider.items.map((k) => k.id), ['kos-2']);
        expect(kosListProvider.items.map((k) => k.id), ['kos-2']);
        expect(find.text('Kos Melati'), findsNothing);
        expect(find.text('Kos Mawar'), findsOneWidget);
        expect(
          find.text('Kos "Kos Melati" berhasil dihapus.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'menekan Batal menutup dialog tanpa menghapus data kos (US07-AC2)',
      (tester) async {
        final store = <Map<String, dynamic>>[
          _sampleKosRow(id: 'kos-1', name: 'Kos Melati'),
        ];
        var deleteCallCount = 0;

        final repository = KosRepository(
          fetchPublicRowsOverride: () async =>
              List<Map<String, dynamic>>.from(store),
          fetchOwnerRowsOverride: (ownerId) async =>
              store.where((row) => row['owner_id'] == ownerId).toList(),
          deleteKosRowsOverride: (kosId) async {
            deleteCallCount++;
            return const <Map<String, dynamic>>[];
          },
        );

        final authProvider = _loggedInAuthProvider();
        final ownerKosProvider = OwnerKosProvider(repository: repository);
        final kosListProvider = KosListProvider(repository: repository);
        await kosListProvider.loadKos();

        await tester.pumpWidget(
          _wrapDashboardWithPublicList(
            authProvider: authProvider,
            ownerKosProvider: ownerKosProvider,
            kosListProvider: kosListProvider,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('delete_kos_kos-1')));
        await tester.pumpAndSettle();
        expect(find.text('Hapus Kos Permanen?'), findsOneWidget);

        await tester.tap(find.byKey(const Key('cancel_delete_button')));
        await tester.pumpAndSettle();

        expect(deleteCallCount, 0);
        expect(find.text('Hapus Kos Permanen?'), findsNothing);
        expect(ownerKosProvider.items.map((k) => k.id), ['kos-1']);
        expect(kosListProvider.items.map((k) => k.id), ['kos-1']);
        expect(find.text('Kos Melati'), findsOneWidget);
      },
    );

    testWidgets(
      'penolakan RLS (0 baris terhapus) menampilkan pesan akses ditolak dan mempertahankan data (US07-AC3)',
      (tester) async {
        final store = <Map<String, dynamic>>[
          _sampleKosRow(
            id: 'kos-other',
            name: 'Kos Milik Lain',
            ownerId: 'owner-a',
          ),
        ];

        final repository = KosRepository(
          fetchPublicRowsOverride: () async =>
              List<Map<String, dynamic>>.from(store),
          fetchOwnerRowsOverride: (ownerId) async =>
              store.where((row) => row['owner_id'] == ownerId).toList(),
          deleteKosRowsOverride: (_) async => const <Map<String, dynamic>>[],
        );

        final authProvider = _loggedInAuthProvider();
        final ownerKosProvider = OwnerKosProvider(repository: repository);
        final kosListProvider = KosListProvider(repository: repository);
        await kosListProvider.loadKos();

        await tester.pumpWidget(
          _wrapDashboardWithPublicList(
            authProvider: authProvider,
            ownerKosProvider: ownerKosProvider,
            kosListProvider: kosListProvider,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('delete_kos_kos-other')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_delete_button')));
        await tester.pumpAndSettle();

        expect(ownerKosProvider.items.map((k) => k.id), ['kos-other']);
        expect(kosListProvider.items.map((k) => k.id), ['kos-other']);
        expect(
          find.text(
            'Akses ditolak. Anda hanya dapat menghapus kos milik Anda sendiri.',
          ),
          findsWidgets,
        );
      },
    );
  });
}
