import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

Map<String, dynamic> _row({
  required String id,
  required String name,
  required String area,
  required int pricePerMonth,
  required String genderType,
  required List<String> facilities,
  required String createdAt,
  int availableRooms = 2,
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
      availableRooms: 0,
    ),
  ];
}

void main() {
  group('KosQueryFilter', () {
    test('nilai bawaan tidak mengaktifkan filter dan urut terbaru', () {
      const filter = KosQueryFilter();

      expect(filter.areaQuery, isEmpty);
      expect(filter.normalizedArea, isEmpty);
      expect(filter.normalizedGender, isNull);
      expect(filter.hasActiveFilters, isFalse);
      expect(filter.sortOrder, KosSortOrder.newest);
    });

    test('spasi saja pada areaQuery dianggap tidak aktif', () {
      const filter = KosQueryFilter(areaQuery: '   ', genderType: '  ');

      expect(filter.normalizedArea, isEmpty);
      expect(filter.normalizedGender, isNull);
      expect(filter.hasActiveFilters, isFalse);
    });

    test('copyWith dapat mengubah dan menghapus field filter opsional', () {
      const initial = KosQueryFilter(
        areaQuery: 'Banyuasri',
        minPrice: 500000,
        maxPrice: 900000,
        genderType: 'Putri',
        facilities: <String>['WiFi', 'AC'],
        sortOrder: KosSortOrder.cheapest,
      );

      final updated = initial.copyWith(
        clearMinPrice: true,
        clearMaxPrice: true,
        clearGenderType: true,
      );

      expect(initial.hasActiveFilters, isTrue);
      expect(updated.areaQuery, 'Banyuasri');
      expect(updated.minPrice, isNull);
      expect(updated.maxPrice, isNull);
      expect(updated.genderType, isNull);
      expect(updated.facilities, <String>['WiFi', 'AC']);
      expect(updated.sortOrder, KosSortOrder.cheapest);
    });
  });

  group('KosRepository.applyFilter', () {
    final models = _dataset().map(KosModel.fromJson).toList();

    test('menyaring area tanpa membedakan huruf besar/kecil', () {
      final result = KosRepository.applyFilter(
        models,
        const KosQueryFilter(areaQuery: 'banyuasri'),
      );

      expect(result.map((e) => e.id), <String>['kos-3', 'kos-2']);
    });

    test('menyaring rentang harga inklusif dan jenis kos', () {
      final result = KosRepository.applyFilter(
        models,
        const KosQueryFilter(
          minPrice: 550000,
          maxPrice: 850000,
          genderType: 'Putra',
        ),
      );

      expect(result.map((e) => e.id), <String>['kos-2', 'kos-1']);
    });

    test('menyaring fasilitas menggunakan logika AND (US02-AC1)', () {
      final result = KosRepository.applyFilter(
        models,
        const KosQueryFilter(facilities: <String>['WiFi', 'AC']),
      );

      expect(result.map((e) => e.id), <String>['kos-4', 'kos-3']);
    });

    test('menggabungkan area, harga, jenis, >= 2 fasilitas, dan urutan termurah (US02-AC1)', () {
      final result = KosRepository.applyFilter(
        models,
        const KosQueryFilter(
          areaQuery: 'Banyuasri',
          minPrice: 600000,
          maxPrice: 1000000,
          genderType: 'Putri',
          facilities: <String>['WiFi', 'AC', 'Kamar Mandi Dalam'],
          sortOrder: KosSortOrder.cheapest,
        ),
      );

      expect(result.map((e) => e.id), <String>['kos-3']);
    });

    test('mengembalikan list kosong bila tidak ada kos yang cocok (US02-AC2)', () {
      final result = KosRepository.applyFilter(
        models,
        const KosQueryFilter(
          areaQuery: 'Kampus Tengah',
          facilities: <String>['WiFi', 'AC'],
        ),
      );

      expect(result, isEmpty);
    });

    test('mengurutkan termurah, termahal, dan terbaru dengan benar', () {
      final cheapest = KosRepository.applyFilter(
        models,
        const KosQueryFilter(sortOrder: KosSortOrder.cheapest),
      );
      final expensive = KosRepository.applyFilter(
        models,
        const KosQueryFilter(sortOrder: KosSortOrder.mostExpensive),
      );
      final newest = KosRepository.applyFilter(
        models,
        const KosQueryFilter(sortOrder: KosSortOrder.newest),
      );

      expect(cheapest.map((e) => e.id), <String>['kos-1', 'kos-2', 'kos-3', 'kos-4']);
      expect(expensive.map((e) => e.id), <String>['kos-4', 'kos-3', 'kos-2', 'kos-1']);
      expect(newest.map((e) => e.id), <String>['kos-4', 'kos-3', 'kos-2', 'kos-1']);
    });
  });

  group('KosListProvider pencarian, filter, dan urutkan', () {
    KosListProvider buildProvider(List<KosQueryFilter> recordedFilters) {
      final allRows = _dataset();
      return KosListProvider(
        repository: KosRepository(
          fetchFilteredPublicRowsOverride: (filter) async {
            recordedFilters.add(filter);
            final allModels = allRows.map(KosModel.fromJson).toList();
            final filtered = KosRepository.applyFilter(allModels, filter);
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

    test('setAreaQuery meneruskan kata kunci area ke repository', () async {
      final recorded = <KosQueryFilter>[];
      final provider = buildProvider(recorded);

      await provider.setAreaQuery('Banyuasri');

      expect(provider.areaQuery, 'Banyuasri');
      expect(provider.hasActiveFilters, isTrue);
      expect(recorded.last.normalizedArea, 'Banyuasri');
      expect(provider.items.map((e) => e.id), <String>['kos-3', 'kos-2']);
    });

    test('applyFilters menduplikasi-hapus fasilitas dan menerapkan filter AND + urutan (US02-AC1)', () async {
      final recorded = <KosQueryFilter>[];
      final provider = buildProvider(recorded);

      await provider.applyFilters(
        areaQuery: 'Banyuasri',
        minPrice: 600000,
        maxPrice: 900000,
        genderType: 'Putri',
        facilities: const <String>['WiFi', 'AC', 'WiFi'],
        sortOrder: KosSortOrder.cheapest,
      );

      expect(provider.selectedFacilities, <String>['WiFi', 'AC']);
      expect(provider.sortOrder, KosSortOrder.cheapest);
      expect(provider.minPrice, 600000);
      expect(provider.maxPrice, 900000);
      expect(provider.genderType, 'Putri');
      expect(provider.items.map((e) => e.id), <String>['kos-3']);
    });

    test('toggleFacility menambah lalu menghapus fasilitas dengan benar', () async {
      final recorded = <KosQueryFilter>[];
      final provider = buildProvider(recorded);

      await provider.toggleFacility('WiFi');
      await provider.toggleFacility('AC');
      expect(provider.selectedFacilities, <String>['WiFi', 'AC']);
      expect(provider.items.map((e) => e.id), <String>['kos-4', 'kos-3']);

      await provider.toggleFacility('AC');
      expect(provider.selectedFacilities, <String>['WiFi']);
      expect(provider.items.length, 4);
    });

    test('setSortOrder mengubah urutan dan memuat ulang sesuai urutan', () async {
      final recorded = <KosQueryFilter>[];
      final provider = buildProvider(recorded);

      await provider.setSortOrder(KosSortOrder.mostExpensive);

      expect(provider.sortOrder, KosSortOrder.mostExpensive);
      expect(
        provider.items.map((e) => e.pricePerMonth),
        <int>[1200000, 850000, 700000, 550000],
      );
    });

    test('isFilterResultEmpty bernilai true hanya saat kosong dan ada filter aktif (US02-AC2)', () async {
      final recorded = <KosQueryFilter>[];
      final provider = buildProvider(recorded);

      await provider.setAreaQuery('Area Tidak Ada');
      expect(provider.isEmpty, isTrue);
      expect(provider.isFilterResultEmpty, isTrue);

      final emptyRepoProvider = KosListProvider(
        repository: KosRepository(
          fetchFilteredPublicRowsOverride: (_) async =>
              <Map<String, dynamic>>[],
        ),
      );
      await emptyRepoProvider.loadKos();
      expect(emptyRepoProvider.isEmpty, isTrue);
      expect(emptyRepoProvider.isFilterResultEmpty, isFalse);
    });

    test('resetFilters mengembalikan semua filter ke awal dan memuat ulang semua kos', () async {
      final recorded = <KosQueryFilter>[];
      final provider = buildProvider(recorded);

      await provider.applyFilters(
        areaQuery: 'Penarukan',
        minPrice: 1000000,
        genderType: 'Campur',
        facilities: const <String>['AC'],
        sortOrder: KosSortOrder.cheapest,
      );
      expect(provider.items.length, 1);

      await provider.resetFilters();

      expect(provider.hasActiveFilters, isFalse);
      expect(provider.sortOrder, KosSortOrder.newest);
      expect(provider.selectedFacilities, isEmpty);
      expect(provider.items.length, 4);
    });

    test('error saat filter tetap mempertahankan filter aktif dan mengisi errorMessage', () async {
      final provider = KosListProvider(
        repository: KosRepository(
          fetchFilteredPublicRowsOverride: (_) async {
            throw const KosRepositoryException(
              'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
              isConnectionError: true,
            );
          },
        ),
      );

      await provider.applyFilters(
        areaQuery: 'Banyuasri',
        facilities: const <String>['WiFi', 'AC'],
      );

      expect(provider.errorMessage, contains('Tidak dapat terhubung'));
      expect(provider.hasActiveFilters, isTrue);
      expect(provider.areaQuery, 'Banyuasri');
      expect(provider.selectedFacilities, <String>['WiFi', 'AC']);
    });
  });
}
