import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

Map<String, dynamic> _row({
  required String id,
  required String name,
  required String area,
  required int pricePerMonth,
  required String genderType,
  required List<String> facilities,
  required String createdAt,
}) {
  return <String, dynamic>{
    'id': id,
    'owner_id': 'owner-1',
    'name': name,
    'area': area,
    'address': 'Jl. Contoh No. 1',
    'price_per_month': pricePerMonth,
    'gender_type': genderType,
    'available_rooms': 2,
    'facilities': facilities,
    'contact_whatsapp': '081234567890',
    'description': null,
    'created_at': createdAt,
    'updated_at': createdAt,
  };
}

List<Map<String, dynamic>> _dataset() {
  return <Map<String, dynamic>>[
    _row(
      id: 'kos-1',
      name: 'Kos Melati Putra',
      area: 'Kampus Tengah',
      pricePerMonth: 550000,
      genderType: 'Putra',
      facilities: const <String>['WiFi', 'Parkir', 'Kasur'],
      createdAt: '2026-11-20T08:00:00Z',
    ),
    _row(
      id: 'kos-2',
      name: 'Kos Harmoni',
      area: 'Banyuasri',
      pricePerMonth: 700000,
      genderType: 'Putra',
      facilities: const <String>['WiFi', 'Kamar Mandi Dalam', 'Parkir'],
      createdAt: '2026-11-22T08:00:00Z',
    ),
    _row(
      id: 'kos-3',
      name: 'Kos Cendana Exclusive',
      area: 'Banyuasri',
      pricePerMonth: 850000,
      genderType: 'Putri',
      facilities: const <String>['WiFi', 'AC', 'Kamar Mandi Dalam', 'Kasur'],
      createdAt: '2026-11-23T08:00:00Z',
    ),
    _row(
      id: 'kos-4',
      name: 'Kos Nusantara Residence',
      area: 'Penarukan',
      pricePerMonth: 1200000,
      genderType: 'Campur',
      facilities: const <String>['WiFi', 'AC', 'Kamar Mandi Dalam', 'Parkir'],
      createdAt: '2026-11-24T08:00:00Z',
    ),
  ];
}

KosListProvider _buildProvider() {
  final rows = _dataset();
  return KosListProvider(
    repository: KosRepository(
      fetchFilteredPublicRowsOverride: (filter) async {
        final models = rows.map(KosModel.fromJson).toList();
        final filtered = KosRepository.applyFilter(models, filter);
        return filtered
            .map(
              (m) => <String, dynamic>{
                'id': m.id,
                'owner_id': m.ownerId,
                'name': m.name,
                'area': m.area,
                'address': m.address,
                'price_per_month': m.pricePerMonth,
                'gender_type': m.genderType,
                'available_rooms': m.availableRooms,
                'facilities': m.facilities,
                'contact_whatsapp': m.contactWhatsapp,
                'description': m.description,
                'created_at': m.createdAt.toIso8601String(),
                'updated_at': m.updatedAt.toIso8601String(),
              },
            )
            .toList();
      },
    ),
  );
}

Widget _wrapScreen(KosListProvider provider) {
  return ChangeNotifierProvider<KosListProvider>.value(
    value: provider,
    child: const MaterialApp(home: KosListScreen()),
  );
}

void main() {
  group('KosListScreen helper validasi & label', () {
    test('parsePriceInput mengekstrak angka dan mengembalikan null saat kosong', () {
      expect(KosListScreen.parsePriceInput('600000'), 600000);
      expect(KosListScreen.parsePriceInput('Rp 750.000'), 750000);
      expect(KosListScreen.parsePriceInput('   '), isNull);
    });

    test('validatePriceRange menolak minPrice > maxPrice', () {
      expect(KosListScreen.validatePriceRange(500000, 900000), isNull);
      expect(KosListScreen.validatePriceRange(500000, null), isNull);
      expect(
        KosListScreen.validatePriceRange(1000000, 500000),
        contains('Harga minimum'),
      );
    });

    test('sortOrderLabel dan countActiveFilterCriteria sesuai spesifikasi', () {
      expect(KosListScreen.sortOrderLabel(KosSortOrder.newest), 'Terbaru');
      expect(KosListScreen.sortOrderLabel(KosSortOrder.cheapest), 'Termurah');
      expect(
        KosListScreen.sortOrderLabel(KosSortOrder.mostExpensive),
        'Termahal',
      );
      expect(
        KosListScreen.countActiveFilterCriteria(
          const KosQueryFilter(
            areaQuery: 'Banyuasri',
            minPrice: 500000,
            genderType: 'Putri',
            facilities: <String>['WiFi', 'AC'],
          ),
        ),
        4,
      );
    });
  });

  group('KosListScreen UI pencarian, filter, dan urutkan', () {
    testWidgets('pencarian area menyaring daftar kos sesuai kata kunci', (
      tester,
    ) async {
      final provider = _buildProvider();
      await tester.pumpWidget(_wrapScreen(provider));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('area_search_field')),
        'Banyuasri',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      expect(find.text('Kos Harmoni'), findsOneWidget);
      expect(find.text('Kos Cendana Exclusive'), findsOneWidget);
      expect(find.text('Kos Melati Putra'), findsNothing);
      expect(find.text('Kos Nusantara Residence'), findsNothing);
    });

    testWidgets(
      'panel filter menerapkan harga, jenis, dan >= 2 fasilitas logika AND (US02-AC1)',
      (tester) async {
        final provider = _buildProvider();
        await tester.pumpWidget(_wrapScreen(provider));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open_filter_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('min_price_field')),
          '600000',
        );
        await tester.enterText(
          find.byKey(const Key('max_price_field')),
          '1000000',
        );
        await tester.tap(find.widgetWithText(ChoiceChip, 'Putri'));
        await tester.tap(find.widgetWithText(FilterChip, 'WiFi'));
        await tester.tap(find.widgetWithText(FilterChip, 'AC'));
        await tester.pump();

        await tester.ensureVisible(
          find.byKey(const Key('apply_filter_button')),
        );
        await tester.tap(find.byKey(const Key('apply_filter_button')));
        await tester.pumpAndSettle();

        expect(find.text('Kos Cendana Exclusive'), findsOneWidget);
        expect(find.text('Kos Harmoni'), findsNothing);
        expect(find.text('Kos Melati Putra'), findsNothing);
        expect(find.text('Kos Nusantara Residence'), findsNothing);
        expect(find.text('Filter (4)'), findsOneWidget);
      },
    );

    testWidgets(
      'panel filter menampilkan error saat harga minimum melebihi maksimum',
      (tester) async {
        final provider = _buildProvider();
        await tester.pumpWidget(_wrapScreen(provider));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open_filter_button')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('min_price_field')),
          '1000000',
        );
        await tester.enterText(
          find.byKey(const Key('max_price_field')),
          '500000',
        );
        await tester.tap(find.byKey(const Key('apply_filter_button')));
        await tester.pump();

        expect(
          find.text('Harga minimum tidak boleh lebih besar dari harga maksimum.'),
          findsOneWidget,
        );
        expect(find.text('Filter Kos'), findsOneWidget);
      },
    );

    testWidgets(
      'dropdown urutan mengubah susunan daftar ke Termurah dan Termahal (US02-AC1)',
      (tester) async {
        final provider = _buildProvider();
        await tester.pumpWidget(_wrapScreen(provider));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('sort_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Termurah').last);
        await tester.pumpAndSettle();

        expect(provider.items.first.name, 'Kos Melati Putra');
        expect(provider.items.last.name, 'Kos Nusantara Residence');

        await tester.tap(find.byKey(const Key('sort_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Termahal').last);
        await tester.pumpAndSettle();

        expect(provider.items.first.name, 'Kos Nusantara Residence');
        expect(provider.items.last.name, 'Kos Melati Putra');
      },
    );

    testWidgets(
      'menampilkan pesan tidak ada kos yang sesuai saat filter kosong dan Reset Filter memulihkan data (US02-AC2)',
      (tester) async {
        final provider = _buildProvider();
        await tester.pumpWidget(_wrapScreen(provider));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('area_search_field')),
          'Area Tidak Ada',
        );
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pumpAndSettle();

        expect(find.text('Tidak ada kos yang sesuai'), findsOneWidget);
        expect(find.text('Reset Filter'), findsOneWidget);

        await tester.tap(find.text('Reset Filter'));
        await tester.pumpAndSettle();

        expect(provider.items.length, 4);
        expect(find.text('Kos Nusantara Residence'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Kos Melati Putra'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Kos Melati Putra'), findsOneWidget);
      },
    );
  });
}
