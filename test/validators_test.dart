import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/core/validators.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('Validators form auth', () {
    test('validateName menolak nama kosong/terlalu pendek dan menerima nama valid', () {
      expect(Validators.validateName(null), 'Nama wajib diisi.');
      expect(Validators.validateName('   '), 'Nama wajib diisi.');
      expect(Validators.validateName('A'), 'Nama minimal 2 karakter.');
      expect(Validators.validateName('Budi Santoso'), isNull);
    });

    test('validateWhatsapp memvalidasi format, awalan, dan panjang digit', () {
      expect(
        Validators.validateWhatsapp(null),
        'Nomor WhatsApp wajib diisi.',
      );
      expect(
        Validators.validateWhatsapp('  '),
        'Nomor WhatsApp wajib diisi.',
      );
      expect(
        Validators.validateWhatsapp('0812abc67890'),
        'Nomor WhatsApp hanya boleh berisi angka.',
      );
      expect(
        Validators.validateWhatsapp('02112345678'),
        'Nomor WhatsApp harus diawali 08 atau +62.',
      );
      expect(
        Validators.validateWhatsapp('+081234567890'),
        'Nomor WhatsApp harus diawali 08 atau +62.',
      );
      expect(
        Validators.validateWhatsapp('08123456'),
        'Nomor WhatsApp harus 10–15 digit.',
      );
      expect(
        Validators.validateWhatsapp('0812345678901234'),
        'Nomor WhatsApp harus 10–15 digit.',
      );

      expect(Validators.validateWhatsapp('081234567890'), isNull);
      expect(Validators.validateWhatsapp('+62 812-3456-7890'), isNull);
      expect(Validators.validateWhatsapp('6281234567890'), isNull);
    });

    test('validateEmail menolak format salah dan menerima email valid', () {
      expect(Validators.validateEmail(''), 'Email wajib diisi.');
      expect(
        Validators.validateEmail('bukan-email'),
        'Format email tidak valid.',
      );
      expect(
        Validators.validateEmail('user@domain'),
        'Format email tidak valid.',
      );
      expect(Validators.validateEmail('pemilik@kosfinder.id'), isNull);
    });

    test('validatePassword memvalidasi panjang minimal', () {
      expect(Validators.validatePassword(null), 'Password wajib diisi.');
      expect(Validators.validatePassword(''), 'Password wajib diisi.');
      expect(
        Validators.validatePassword('12345'),
        'Password minimal 6 karakter.',
      );
      expect(Validators.validatePassword('123456'), isNull);
      expect(
        Validators.validatePassword('1234567', minLength: 8),
        'Password minimal 8 karakter.',
      );
    });
  });

  group('OwnerProfile', () {
    test('fromJson dan toInsertJson mem-parsing serta merapikan data profil', () {
      final profile = OwnerProfile.fromJson(<String, dynamic>{
        'id': 'user-1',
        'full_name': 'Budi Santoso',
        'whatsapp': '081234567801',
        'created_at': '2026-11-28T08:00:00Z',
      });

      expect(profile.id, 'user-1');
      expect(profile.fullName, 'Budi Santoso');
      expect(profile.whatsapp, '081234567801');
      expect(profile.createdAt, DateTime.parse('2026-11-28T08:00:00Z'));

      const unsaved = OwnerProfile(
        id: ' user-2 ',
        fullName: ' Siti Aminah ',
        whatsapp: ' 081234567802 ',
      );
      expect(unsaved.toInsertJson(), <String, dynamic>{
        'id': 'user-2',
        'full_name': 'Siti Aminah',
        'whatsapp': '081234567802',
      });
    });

    test('fromJson mendukung created_at bernilai null', () {
      final profile = OwnerProfile.fromJson(<String, dynamic>{
        'id': 'user-3',
        'full_name': 'Made Wijaya',
        'whatsapp': '081234567803',
        'created_at': null,
      });

      expect(profile.createdAt, isNull);
    });
  });

  group('AuthRepository', () {
    test('signUp mengembalikan OwnerProfile saat pendaftaran berhasil (US04-AC1)', () async {
      final repo = AuthRepository(
        signUpOverride: ({
          required fullName,
          required whatsapp,
          required email,
          required password,
        }) async {
          return OwnerProfile(
            id: 'uid-1',
            fullName: fullName.trim(),
            whatsapp: whatsapp.trim(),
          );
        },
      );

      final profile = await repo.signUp(
        fullName: ' Budi Santoso ',
        whatsapp: ' 081234567801 ',
        email: 'budi@example.com',
        password: 'password123',
      );

      expect(profile.id, 'uid-1');
      expect(profile.fullName, 'Budi Santoso');
      expect(profile.whatsapp, '081234567801');
    });

    test('signIn mengembalikan profil dan currentUserId membaca sesi aktif (US04-AC1)', () async {
      final repo = AuthRepository(
        currentUserIdOverride: () => 'uid-1',
        signInOverride: ({required email, required password}) async {
          return const OwnerProfile(
            id: 'uid-1',
            fullName: 'Budi Santoso',
            whatsapp: '081234567801',
          );
        },
      );

      final profile = await repo.signIn(
        email: 'budi@example.com',
        password: 'password123',
      );

      expect(repo.currentUserId, 'uid-1');
      expect(repo.isLoggedIn, isTrue);
      expect(profile?.fullName, 'Budi Santoso');
    });

    test('memetakan email duplikat, kredensial salah, offline, dan PostgrestException (US04-AC2)', () async {
      final duplicateRepo = AuthRepository(
        signUpOverride: ({
          required fullName,
          required whatsapp,
          required email,
          required password,
        }) async {
          throw const AuthException('User already registered');
        },
      );

      await expectLater(
        duplicateRepo.signUp(
          fullName: 'Budi',
          whatsapp: '081234567801',
          email: 'budi@example.com',
          password: 'password123',
        ),
        throwsA(
          isA<AuthRepositoryException>()
              .having((e) => e.message, 'message', contains('sudah terdaftar'))
              .having((e) => e.isConnectionError, 'isConnectionError', isFalse),
        ),
      );

      final wrongCredRepo = AuthRepository(
        signInOverride: ({required email, required password}) async {
          throw const AuthException('Invalid login credentials');
        },
      );

      await expectLater(
        wrongCredRepo.signIn(email: 'budi@example.com', password: 'salah'),
        throwsA(
          isA<AuthRepositoryException>().having(
            (e) => e.message,
            'message',
            'Email atau password salah.',
          ),
        ),
      );

      final offlineRepo = AuthRepository(
        signInOverride: ({required email, required password}) async {
          throw Exception('SocketException: Failed host lookup');
        },
      );

      await expectLater(
        offlineRepo.signIn(email: 'budi@example.com', password: 'password123'),
        throwsA(
          isA<AuthRepositoryException>()
              .having((e) => e.isConnectionError, 'isConnectionError', isTrue),
        ),
      );

      final postgrestRepo = AuthRepository(
        fetchProfileOverride: () async {
          throw const PostgrestException(message: 'RLS violation');
        },
      );

      await expectLater(
        postgrestRepo.fetchCurrentProfile(),
        throwsA(
          isA<AuthRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('RLS violation'),
          ),
        ),
      );
    });
  });
}
