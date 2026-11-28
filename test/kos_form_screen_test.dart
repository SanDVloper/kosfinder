import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/core/validators.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/owner_dashboard_screen.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _createdRow(String id, String ownerId, KosDraft draft) {
  return <String, dynamic>{
    'id': id,
    'owner_id': ownerId,
    'name': draft.name.trim(),
    'area': draft.area.trim(),
    'address': draft.address.trim(),
    'price_per_month': draft.pricePerMonth,
    'gender_type': draft.genderType,
    'available_rooms': draft.availableRooms,
    'facilities': draft.facilities,
    'contact_whatsapp': draft.contactWhatsapp.trim(),
    'description': draft.description?.trim().isEmpty == true
        ? null
        : draft.description?.trim(),
    'created_at': '2026-11-28T10:00:00Z',
    'updated_at': '2026-11-28T10:00:00Z',
  };
}

void main() {
  group('Validators form kos', () {
    test('validateRequiredText menolak kosong/spasi', () {
      expect(
        Validators.validateRequiredText(null, 'Nama kos'),
        'Nama kos wajib diisi.',
      );
      expect(
        Validators.validateRequiredText('   ', 'Area'),
        'Area wajib diisi.',
      );
      expect(Validators.validateRequiredText('Banyuasri', 'Area'), isNull);
    });

    test('validatePricePerMonth wajib angka > 0', () {
      expect(
        Validators.validatePricePerMonth(''),
        'Harga per bulan wajib diisi.',
      );
      expect(
        Validators.validatePricePerMonth('abc'),
        'Harga harus berupa angka yang valid.',
      );
      expect(
        Validators.validatePricePerMonth('0'),
        'Harga per bulan harus lebih dari 0.',
      );
      expect(
        Validators.validatePricePerMonth('-100000'),
        'Harga per bulan harus lebih dari 0.',
      );
      expect(Validators.validatePricePerMonth('550000'), isNull);
      expect(Validators.validatePricePerMonth('550.000'), isNull);
    });

    test('validateAvailableRooms wajib angka bulat >= 0', () {
      expect(
        Validators.validateAvailableRooms(''),
        'Jumlah kamar kosong wajib diisi.',
      );
      expect(
        Validators.validateAvailableRooms('abc'),
        'Jumlah kamar harus berupa angka bulat.',
      );
      expect(
        Validators.validateAvailableRooms('-1'),
        'Jumlah kamar tidak boleh kurang dari 0.',
      );
      expect(Validators.validateAvailableRooms('0'), isNull);
      expect(Validators.validateAvailableRooms('4'), isNull);
    });

    test('validateGenderType wajib Putra, Putri, atau Campur', () {
      expect(
        Validators.validateGenderType(null),
        'Jenis kos wajib dipilih.',
      );
      expect(
        Validators.validateGenderType('Lainnya'),
        'Jenis kos wajib dipilih.',
      );
      expect(Validators.validateGenderType('Putri'), isNull);
    });
  });

  group('KosFormScreen mode Tambah Kos', () {
    Widget buildApp({
      required AuthProvider authProvider,
      required OwnerKosProvider ownerKosProvider,
      required KosListProvider kosListProvider,
    }) {
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
          ChangeNotifierProvider<OwnerKosProvider>.value(
            value: ownerKosProvider,
          ),
          ChangeNotifierProvider<KosListProvider>.value(
            value: kosListProvider,
          ),
        ],
        child: const MaterialApp(home: OwnerDashboardScreen()),
      );
    }

    AuthProvider makeAuth() => AuthProvider(
          repository: AuthRepository(
            currentUserIdOverride: () => 'owner-a',
            fetchProfileOverride: () async => const OwnerProfile(
              id: 'owner-a',
              fullName: 'Budi Santoso',
              whatsapp: '081234567801',
            ),
          ),
        );

    testWidgets(
      'menambah kos baru valid memperbarui daftar pemilik dan menyegarkan daftar publik (US05-AC1)',
      (tester) async {
        final storedRows = <Map<String, dynamic>>[];
        var counter = 0;

        final repo = KosRepository(
          fetchPublicRowsOverride: () async => List<Map<String, dynamic>>.from(
            storedRows,
          ),
          fetchOwnerRowsOverride: (_) async => List<Map<String, dynamic>>.from(
            storedRows,
          ),
          createKosRowOverride: (ownerId, draft) async {
            counter++;
            final row = _createdRow('kos-$counter', ownerId, draft);
            storedRows.insert(0, row);
            return row;
          },
        );

        final ownerKosProvider = OwnerKosProvider(repository: repo);
        final kosListProvider = KosListProvider(repository: repo);

        await tester.pumpWidget(
          buildApp(
            authProvider: makeAuth(),
            ownerKosProvider: ownerKosProvider,
            kosListProvider: kosListProvider,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_kos_fab')));
        await tester.pumpAndSettle();

        expect(find.text('Tambah Kos'), findsOneWidget);

        await tester.enterText(
          find.byKey(const Key('kos_name_field')),
          'Kos Melati Putra',
        );
        await tester.enterText(
          find.byKey(const Key('kos_area_field')),
          'Kampus Tengah',
        );
        await tester.enterText(
          find.byKey(const Key('kos_address_field')),
          'Jl. Udayana No. 12',
        );
        await tester.enterText(
          find.byKey(const Key('kos_price_field')),
          '650000',
        );

        await tester.tap(find.byKey(const Key('kos_gender_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Putra').last);
        await tester.pumpAndSettle();

        await tester.enterText(find.byKey(const Key('kos_rooms_field')), '2');
        await tester.ensureVisible(find.widgetWithText(FilterChip, 'WiFi'));
        await tester.tap(find.widgetWithText(FilterChip, 'WiFi'));
        await tester.enterText(
          find.byKey(const Key('kos_description_field')),
          'Dekat kampus',
        );

        await tester.ensureVisible(find.byKey(const Key('kos_submit_button')));
        await tester.tap(find.byKey(const Key('kos_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Kelola Kos'), findsOneWidget);
        expect(find.text('Kos Melati Putra'), findsOneWidget);
        expect(ownerKosProvider.items.length, 1);
        expect(kosListProvider.items.length, 1);
      },
    );

    testWidgets(
      'menolak input kosong, harga <= 0, kamar < 0, dan WA tidak valid di form (US05-AC2)',
      (tester) async {
        var called = false;
        final repo = KosRepository(
          fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[],
          createKosRowOverride: (ownerId, draft) async {
            called = true;
            return _createdRow('kos-1', ownerId, draft);
          },
        );

        await tester.pumpWidget(
          buildApp(
            authProvider: makeAuth(),
            ownerKosProvider: OwnerKosProvider(repository: repo),
            kosListProvider: KosListProvider(repository: repo),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_kos_fab')));
        await tester.pumpAndSettle();

        await tester.enterText(find.byKey(const Key('kos_price_field')), '0');
        await tester.enterText(find.byKey(const Key('kos_rooms_field')), '-1');
        await tester.enterText(
          find.byKey(const Key('kos_whatsapp_field')),
          '123',
        );

        await tester.ensureVisible(find.byKey(const Key('kos_submit_button')));
        await tester.tap(find.byKey(const Key('kos_submit_button')));
        await tester.pump();

        expect(called, isFalse);
        expect(find.text('Nama kos wajib diisi.'), findsOneWidget);
        expect(find.text('Area wajib diisi.'), findsOneWidget);
        expect(find.text('Alamat lengkap wajib diisi.'), findsOneWidget);
        expect(find.text('Harga per bulan harus lebih dari 0.'), findsOneWidget);
        expect(find.text('Jenis kos wajib dipilih.'), findsOneWidget);
        expect(
          find.text('Jumlah kamar tidak boleh kurang dari 0.'),
          findsOneWidget,
        );
        expect(
          find.text('Nomor WhatsApp harus diawali 08 atau +62.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'menjaga isian form tetap utuh dan menampilkan error saat koneksi gagal (US05-AC3)',
      (tester) async {
        final repo = KosRepository(
          fetchOwnerRowsOverride: (_) async => <Map<String, dynamic>>[],
          createKosRowOverride: (_, _) async {
            throw const KosRepositoryException(
              'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
              isConnectionError: true,
            );
          },
        );

        await tester.pumpWidget(
          buildApp(
            authProvider: makeAuth(),
            ownerKosProvider: OwnerKosProvider(repository: repo),
            kosListProvider: KosListProvider(repository: repo),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_kos_fab')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('kos_name_field')),
          'Kos Offline Test',
        );
        await tester.enterText(
          find.byKey(const Key('kos_area_field')),
          'Banyuasri',
        );
        await tester.enterText(
          find.byKey(const Key('kos_address_field')),
          'Jl. Ahmad Yani No. 5',
        );
        await tester.enterText(
          find.byKey(const Key('kos_price_field')),
          '700000',
        );
        await tester.tap(find.byKey(const Key('kos_gender_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Putri').last);
        await tester.pumpAndSettle();
        await tester.enterText(find.byKey(const Key('kos_rooms_field')), '3');

        await tester.ensureVisible(find.byKey(const Key('kos_submit_button')));
        await tester.tap(find.byKey(const Key('kos_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
          ),
          findsOneWidget,
        );
        expect(find.text('Tambah Kos'), findsOneWidget);
        expect(find.text('Kos Offline Test'), findsOneWidget);
        expect(find.text('Banyuasri'), findsOneWidget);
        expect(find.text('Jl. Ahmad Yani No. 5'), findsOneWidget);
      },
    );
  });
}
