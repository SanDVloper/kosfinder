import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

KosModel _sampleKos({
  int availableRooms = 2,
  String? description = 'Kamar bersih, listrik token masing-masing.',
  List<String> facilities = const <String>[
    'WiFi',
    'AC',
    'Kamar Mandi Dalam',
  ],
  String contactWhatsapp = '081234567804',
}) {
  return KosModel(
    id: 'kos-1',
    ownerId: 'owner-1',
    name: 'Kos Cendana Exclusive',
    area: 'Banyuasri',
    address: 'Jl. WR Supratman No. 8',
    pricePerMonth: 850000,
    genderType: 'Putri',
    availableRooms: availableRooms,
    facilities: facilities,
    contactWhatsapp: contactWhatsapp,
    description: description,
    createdAt: DateTime.utc(2026, 11, 24),
    updatedAt: DateTime.utc(2026, 11, 24),
  );
}

void main() {
  group('KosDetailScreen.buildWhatsAppUri', () {
    test('mengonversi awalan 0 menjadi 62 dan menyertakan pesan nama kos', () {
      final uri = KosDetailScreen.buildWhatsAppUri(
        '0812-3456-7801',
        kosName: 'Kos Melati Putra',
      );

      expect(uri, isNotNull);
      expect(uri!.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/6281234567801');
      expect(uri.queryParameters['text'], contains('Kos Melati Putra'));
    });

    test('mempertahankan awalan +62 dan menghapus spasi/tanda baca', () {
      final uri = KosDetailScreen.buildWhatsAppUri('+62 812 3456 7801');

      expect(uri, isNotNull);
      expect(uri!.toString(), 'https://wa.me/6281234567801');
    });

    test('mengembalikan null untuk nomor kosong atau tanpa digit', () {
      expect(KosDetailScreen.buildWhatsAppUri('   '), isNull);
      expect(KosDetailScreen.buildWhatsAppUri('abc'), isNull);
    });
  });

  group('KosDetailScreen', () {
    testWidgets(
      'menampilkan detail lengkap kos tanpa gambar (US01-AC1)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: KosDetailScreen(kos: _sampleKos()),
          ),
        );

        expect(find.byType(Image), findsNothing);
        expect(find.text('Detail Kos'), findsOneWidget);
        expect(find.text('Kos Cendana Exclusive'), findsOneWidget);
        expect(find.text('Putri'), findsOneWidget);
        expect(find.text('2 kamar tersedia'), findsOneWidget);
        expect(find.text('Rp 850.000 / bulan'), findsOneWidget);
        expect(find.text('Banyuasri'), findsOneWidget);
        expect(find.text('Jl. WR Supratman No. 8'), findsOneWidget);
        expect(find.text('WiFi'), findsOneWidget);
        expect(find.text('AC'), findsOneWidget);
        expect(find.text('Kamar Mandi Dalam'), findsOneWidget);
        expect(find.text('Deskripsi'), findsOneWidget);
        expect(
          find.text('Kamar bersih, listrik token masing-masing.'),
          findsOneWidget,
        );
        expect(find.text('081234567804'), findsOneWidget);
      },
    );

    testWidgets(
      'menampilkan label Penuh saat kamar 0 dan menyembunyikan bagian Deskripsi jika null',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: KosDetailScreen(
              kos: _sampleKos(availableRooms: 0, description: null),
            ),
          ),
        );

        expect(find.text('Penuh'), findsOneWidget);
        expect(find.text('Deskripsi'), findsNothing);
      },
    );

    testWidgets(
      'tombol Hubungi via WhatsApp memanggil launcher dengan URI wa.me (US03-AC1)',
      (tester) async {
        Uri? launchedUri;
        await tester.pumpWidget(
          MaterialApp(
            home: KosDetailScreen(
              kos: _sampleKos(),
              launchExternalUrl: (uri) async {
                launchedUri = uri;
                return true;
              },
            ),
          ),
        );

        await tester.ensureVisible(find.text('Hubungi via WhatsApp'));
        await tester.tap(find.text('Hubungi via WhatsApp'));
        await tester.pumpAndSettle();

        expect(launchedUri, isNotNull);
        expect(launchedUri!.host, 'wa.me');
        expect(launchedUri!.path, '/6281234567804');
      },
    );

    testWidgets(
      'menampilkan panduan salin saat WhatsApp gagal dibuka (US03-AC2)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: KosDetailScreen(
              kos: _sampleKos(),
              launchExternalUrl: (_) async => false,
            ),
          ),
        );

        await tester.ensureVisible(find.text('Hubungi via WhatsApp'));
        await tester.tap(find.text('Hubungi via WhatsApp'));
        await tester.pump();

        expect(
          find.text(
            'Tidak dapat membuka WhatsApp. Silakan salin nomor kontak secara manual.',
          ),
          findsOneWidget,
        );
        expect(find.text('Salin'), findsOneWidget);
      },
    );

    testWidgets(
      'tombol Salin Nomor menyalin kontak dan menampilkan notifikasi konfirmasi (US03-AC2)',
      (tester) async {
        String? copiedText;
        await tester.pumpWidget(
          MaterialApp(
            home: KosDetailScreen(
              kos: _sampleKos(),
              copyToClipboard: (text) async {
                copiedText = text;
              },
            ),
          ),
        );

        await tester.ensureVisible(find.text('Salin Nomor'));
        await tester.tap(find.text('Salin Nomor'));
        await tester.pump();

        expect(copiedText, '081234567804');
        expect(find.text('Nomor kontak berhasil disalin.'), findsOneWidget);
      },
    );
  });

  group('Navigasi KosListScreen ke KosDetailScreen', () {
    testWidgets(
      'tap kartu kos pada KosListScreen membuka KosDetailScreen (US01-AC1)',
      (tester) async {
        final provider = KosListProvider(
          repository: KosRepository(
            fetchPublicRowsOverride: () async => <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'kos-1',
                'owner_id': 'owner-1',
                'name': 'Kos Cendana Exclusive',
                'area': 'Banyuasri',
                'address': 'Jl. WR Supratman No. 8',
                'price_per_month': 850000,
                'gender_type': 'Putri',
                'available_rooms': 2,
                'facilities': <String>['WiFi', 'AC', 'Kamar Mandi Dalam'],
                'contact_whatsapp': '081234567804',
                'description': 'Kamar bersih, listrik token masing-masing.',
                'created_at': '2026-11-24T08:00:00Z',
                'updated_at': '2026-11-24T08:00:00Z',
              },
            ],
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<KosListProvider>.value(
            value: provider,
            child: const MaterialApp(home: KosListScreen()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Kos Cendana Exclusive'));
        await tester.pumpAndSettle();

        expect(find.text('Detail Kos'), findsOneWidget);
        expect(find.text('Jl. WR Supratman No. 8'), findsOneWidget);
        expect(find.text('Hubungi via WhatsApp'), findsOneWidget);
        expect(find.text('Salin Nomor'), findsOneWidget);
      },
    );
  });
}
