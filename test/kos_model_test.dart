import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/core/validators.dart';
import 'package:kosfinder/models/kos_model.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Map<String, dynamic> _sampleRow({
  String id = 'kos-1',
  int pricePerMonth = 550000,
  int availableRooms = 3,
  List<String>? facilities = const <String>['WiFi', 'Parkir', 'Kasur'],
  String? description = 'Dekat gerbang kampus.',
  String? updatedAt = '2026-11-24T09:00:00Z',
}) {
  return <String, dynamic>{
    'id': id,
    'owner_id': 'owner-1',
    'name': 'Kos Melati Putra',
    'area': 'Kampus Tengah',
    'address': 'Jl. Udayana No. 12',
    'price_per_month': pricePerMonth,
    'gender_type': 'Putra',
    'available_rooms': availableRooms,
    'facilities': facilities,
    'contact_whatsapp': '081234567801',
    'description': description,
    'created_at': '2026-11-24T08:00:00Z',
    'updated_at': ?updatedAt,
  };
}

void main() {
  group('KosModel', () {
    test('fromJson mem-parsing baris lengkap dengan tipe data yang benar', () {
      final kos = KosModel.fromJson(_sampleRow());

      expect(kos.id, 'kos-1');
      expect(kos.ownerId, 'owner-1');
      expect(kos.name, 'Kos Melati Putra');
      expect(kos.area, 'Kampus Tengah');
      expect(kos.address, 'Jl. Udayana No. 12');
      expect(kos.pricePerMonth, 550000);
      expect(kos.genderType, 'Putra');
      expect(kos.availableRooms, 3);
      expect(kos.isFull, isFalse);
      expect(kos.facilities, <String>['WiFi', 'Parkir', 'Kasur']);
      expect(kos.contactWhatsapp, '081234567801');
      expect(kos.description, 'Dekat gerbang kampus.');
      expect(kos.createdAt, DateTime.parse('2026-11-24T08:00:00Z'));
      expect(kos.updatedAt, DateTime.parse('2026-11-24T09:00:00Z'));
    });

    test('isFull bernilai true saat available_rooms bernilai 0', () {
      final kos = KosModel.fromJson(_sampleRow(availableRooms: 0));

      expect(kos.availableRooms, 0);
      expect(kos.isFull, isTrue);
    });

    test('fromJson menormalisasi description kosong, facilities null, dan updated_at null', () {
      final kosNullDesc = KosModel.fromJson(
        _sampleRow(
          description: null,
          facilities: null,
          updatedAt: null,
        ),
      );
      final kosBlankDesc = KosModel.fromJson(_sampleRow(description: '   '));

      expect(kosNullDesc.description, isNull);
      expect(kosBlankDesc.description, isNull);
      expect(kosNullDesc.facilities, isEmpty);
      expect(kosNullDesc.updatedAt, kosNullDesc.createdAt);
    });

    test('toWriteJson menghasilkan payload rapi dengan harga angka dan trim teks', () {
      final kos = KosModel(
        id: 'kos-2',
        ownerId: ' owner-2 ',
        name: ' Kos Anggrek ',
        area: ' Banyuasri ',
        address: ' Jl. WR Supratman No. 8 ',
        pricePerMonth: 850000,
        genderType: ' Putri ',
        availableRooms: 2,
        facilities: const <String>['WiFi', 'AC'],
        contactWhatsapp: ' 081234567804 ',
        description: '   ',
        createdAt: DateTime.utc(2026, 11, 24),
        updatedAt: DateTime.utc(2026, 11, 24),
      );

      final json = kos.toWriteJson();

      expect(json['owner_id'], 'owner-2');
      expect(json['name'], 'Kos Anggrek');
      expect(json['area'], 'Banyuasri');
      expect(json['address'], 'Jl. WR Supratman No. 8');
      expect(json['price_per_month'], 850000);
      expect(json['price_per_month'], isA<int>());
      expect(json['gender_type'], 'Putri');
      expect(json['available_rooms'], 2);
      expect(json['facilities'], <String>['WiFi', 'AC']);
      expect(json['contact_whatsapp'], '081234567804');
      expect(json['description'], isNull);
    });
  });

  group('Validators', () {
    test('formatRupiah memformat angka positif, nol, dan negatif', () {
      expect(Validators.formatRupiah(0), 'Rp 0');
      expect(Validators.formatRupiah(500), 'Rp 500');
      expect(Validators.formatRupiah(1000), 'Rp 1.000');
      expect(Validators.formatRupiah(550000), 'Rp 550.000');
      expect(Validators.formatRupiah(1200000), 'Rp 1.200.000');
      expect(Validators.formatRupiah(-75000), '-Rp 75.000');
    });

    test('konstanta fasilitas baku dan jenis kos sesuai spesifikasi', () {
      expect(Validators.standardFacilities.length, 6);
      expect(
        Validators.standardFacilities,
        containsAll(<String>[
          'WiFi',
          'AC',
          'Kamar Mandi Dalam',
          'Parkir',
          'Kasur',
          'Lemari',
        ]),
      );
      expect(Validators.genderTypes, <String>['Putra', 'Putri', 'Campur']);
    });
  });

  group('KosRepository.fetchPublicKos', () {
    test('mengembalikan daftar KosModel saat data tersedia (US01-AC1)', () async {
      final repo = KosRepository(
        fetchPublicRowsOverride: () async => <Map<String, dynamic>>[
          _sampleRow(id: 'kos-1', availableRooms: 3),
          _sampleRow(id: 'kos-2', availableRooms: 0, pricePerMonth: 1200000),
        ],
      );

      final result = await repo.fetchPublicKos();

      expect(result.length, 2);
      expect(result.first.id, 'kos-1');
      expect(result.last.isFull, isTrue);
      expect(result.last.pricePerMonth, 1200000);
    });

    test('mengembalikan daftar kosong tanpa error saat data kosong (US01-AC2)', () async {
      final repo = KosRepository(
        fetchPublicRowsOverride: () async => <Map<String, dynamic>>[],
      );

      final result = await repo.fetchPublicKos();

      expect(result, isEmpty);
    });

    test('melempar KosRepositoryException koneksi saat jaringan gagal (US01-AC3)', () async {
      final repo = KosRepository(
        fetchPublicRowsOverride: () async {
          throw Exception('SocketException: Failed host lookup');
        },
      );

      await expectLater(
        repo.fetchPublicKos(),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.isConnectionError, 'isConnectionError', isTrue),
        ),
      );
    });

    test('melempar KosRepositoryException non-koneksi saat PostgrestException', () async {
      final repo = KosRepository(
        fetchPublicRowsOverride: () async {
          throw const PostgrestException(message: 'Permission denied');
        },
      );

      await expectLater(
        repo.fetchPublicKos(),
        throwsA(
          isA<KosRepositoryException>()
              .having((e) => e.isConnectionError, 'isConnectionError', isFalse)
              .having((e) => e.message, 'message', contains('Permission denied')),
        ),
      );
    });
  });
}
