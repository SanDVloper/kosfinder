import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:kosfinder/screens/owner_auth_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Widget _wrapAuthScreen(AuthProvider authProvider) {
  return ChangeNotifierProvider<AuthProvider>.value(
    value: authProvider,
    child: const MaterialApp(home: OwnerAuthScreen()),
  );
}

void main() {
  group('AuthProvider', () {
    test('register berhasil memperbarui profil dan status login (US04-AC1)', () async {
      final provider = AuthProvider(
        repository: AuthRepository(
          currentUserIdOverride: () => null,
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
        ),
      );

      final result = await provider.register(
        fullName: 'Budi Santoso',
        whatsapp: '081234567801',
        email: 'budi@example.com',
        password: 'password123',
      );

      expect(result, isTrue);
      expect(provider.isLoggedIn, isTrue);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.profile?.fullName, 'Budi Santoso');
      expect(provider.currentUserId, 'uid-1');
    });

    test('login berhasil memperbarui profil dan status login (US04-AC1)', () async {
      final provider = AuthProvider(
        repository: AuthRepository(
          currentUserIdOverride: () => null,
          signInOverride: ({required email, required password}) async {
            return const OwnerProfile(
              id: 'uid-2',
              fullName: 'Siti Aminah',
              whatsapp: '081234567802',
            );
          },
        ),
      );

      final result = await provider.login(
        email: 'siti@example.com',
        password: 'password123',
      );

      expect(result, isTrue);
      expect(provider.isLoggedIn, isTrue);
      expect(provider.profile?.fullName, 'Siti Aminah');
      expect(provider.errorMessage, isNull);
    });

    test('menangani error duplikat, kredensial salah, dan offline (US04-AC2)', () async {
      final duplicateProvider = AuthProvider(
        repository: AuthRepository(
          currentUserIdOverride: () => null,
          signUpOverride: ({
            required fullName,
            required whatsapp,
            required email,
            required password,
          }) async {
            throw const AuthException('User already registered');
          },
        ),
      );

      expect(
        await duplicateProvider.register(
          fullName: 'Budi',
          whatsapp: '081234567801',
          email: 'budi@example.com',
          password: 'password123',
        ),
        isFalse,
      );
      expect(duplicateProvider.isLoggedIn, isFalse);
      expect(duplicateProvider.errorMessage, contains('sudah terdaftar'));

      final wrongCredProvider = AuthProvider(
        repository: AuthRepository(
          currentUserIdOverride: () => null,
          signInOverride: ({required email, required password}) async {
            throw const AuthException('Invalid login credentials');
          },
        ),
      );

      expect(
        await wrongCredProvider.login(
          email: 'budi@example.com',
          password: 'salah',
        ),
        isFalse,
      );
      expect(wrongCredProvider.errorMessage, 'Email atau password salah.');

      final offlineProvider = AuthProvider(
        repository: AuthRepository(
          currentUserIdOverride: () => null,
          signInOverride: ({required email, required password}) async {
            throw Exception('SocketException: Failed host lookup');
          },
        ),
      );

      expect(
        await offlineProvider.login(
          email: 'budi@example.com',
          password: 'password123',
        ),
        isFalse,
      );
      expect(offlineProvider.errorMessage, contains('Tidak dapat terhubung'));
    });
  });

  group('OwnerAuthScreen', () {
    testWidgets(
      'tab Daftar dengan data valid langsung masuk ke OwnerDashboardScreen (US04-AC1)',
      (tester) async {
        final provider = AuthProvider(
          repository: AuthRepository(
            currentUserIdOverride: () => null,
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
          ),
        );

        await tester.pumpWidget(_wrapAuthScreen(provider));

        await tester.tap(find.text('Daftar'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('register_name_field')),
          'Budi Santoso',
        );
        await tester.enterText(
          find.byKey(const Key('register_whatsapp_field')),
          '081234567801',
        );
        await tester.enterText(
          find.byKey(const Key('register_email_field')),
          'budi@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('register_password_field')),
          'password123',
        );

        await tester.ensureVisible(
          find.byKey(const Key('register_submit_button')),
        );
        await tester.tap(find.byKey(const Key('register_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Kelola Kos'), findsOneWidget);
        expect(find.text('Halo, Budi Santoso'), findsOneWidget);
        expect(find.text('WhatsApp: 081234567801'), findsOneWidget);
      },
    );

    testWidgets(
      'tab Daftar menampilkan pesan validasi saat kolom tidak valid dan tidak memanggil repository',
      (tester) async {
        var called = false;
        final provider = AuthProvider(
          repository: AuthRepository(
            currentUserIdOverride: () => null,
            signUpOverride: ({
              required fullName,
              required whatsapp,
              required email,
              required password,
            }) async {
              called = true;
              return const OwnerProfile(
                id: 'uid-1',
                fullName: 'X',
                whatsapp: '081234567801',
              );
            },
          ),
        );

        await tester.pumpWidget(_wrapAuthScreen(provider));
        await tester.tap(find.text('Daftar'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const Key('register_submit_button')),
        );
        await tester.tap(find.byKey(const Key('register_submit_button')));
        await tester.pump();

        expect(called, isFalse);
        expect(find.text('Nama wajib diisi.'), findsOneWidget);
        expect(find.text('Nomor WhatsApp wajib diisi.'), findsOneWidget);
        expect(find.text('Email wajib diisi.'), findsOneWidget);
        expect(find.text('Password wajib diisi.'), findsOneWidget);
      },
    );

    testWidgets(
      'tab Masuk menampilkan pesan kredensial salah dan offline (US04-AC2)',
      (tester) async {
        var offline = false;
        final provider = AuthProvider(
          repository: AuthRepository(
            currentUserIdOverride: () => null,
            signInOverride: ({required email, required password}) async {
              if (offline) {
                throw Exception('SocketException: Failed host lookup');
              }
              throw const AuthException('Invalid login credentials');
            },
          ),
        );

        await tester.pumpWidget(_wrapAuthScreen(provider));

        await tester.enterText(
          find.byKey(const Key('login_email_field')),
          'budi@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('login_password_field')),
          'password123',
        );
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(find.text('Email atau password salah.'), findsOneWidget);
        expect(find.text('Akses Pemilik Kos'), findsOneWidget);

        offline = true;
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'tab Daftar menampilkan pesan email sudah terdaftar (US04-AC2)',
      (tester) async {
        final provider = AuthProvider(
          repository: AuthRepository(
            currentUserIdOverride: () => null,
            signUpOverride: ({
              required fullName,
              required whatsapp,
              required email,
              required password,
            }) async {
              throw const AuthException('User already registered');
            },
          ),
        );

        await tester.pumpWidget(_wrapAuthScreen(provider));
        await tester.tap(find.text('Daftar'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('register_name_field')),
          'Budi Santoso',
        );
        await tester.enterText(
          find.byKey(const Key('register_whatsapp_field')),
          '081234567801',
        );
        await tester.enterText(
          find.byKey(const Key('register_email_field')),
          'budi@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('register_password_field')),
          'password123',
        );
        await tester.ensureVisible(
          find.byKey(const Key('register_submit_button')),
        );
        await tester.tap(find.byKey(const Key('register_submit_button')));
        await tester.pumpAndSettle();

        expect(
          find.text(
            'Email sudah terdaftar. Silakan masuk atau gunakan email lain.',
          ),
          findsOneWidget,
        );
      },
    );
  });

  group('Navigasi tombol Pemilik di KosListScreen', () {
    Widget wrapHome(AuthProvider authProvider) {
      final kosProvider = KosListProvider(
        repository: KosRepository(
          fetchPublicRowsOverride: () async => <Map<String, dynamic>>[],
        ),
      );
      return MultiProvider(
        providers: [
          ChangeNotifierProvider<KosListProvider>.value(value: kosProvider),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: const MaterialApp(home: KosListScreen()),
      );
    }

    testWidgets('membuka OwnerAuthScreen saat belum login', (tester) async {
      final authProvider = AuthProvider(
        repository: AuthRepository(currentUserIdOverride: () => null),
      );

      await tester.pumpWidget(wrapHome(authProvider));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('owner_access_button')));
      await tester.pumpAndSettle();

      expect(find.text('Akses Pemilik Kos'), findsOneWidget);
    });

    testWidgets('langsung membuka OwnerDashboardScreen saat sudah login', (
      tester,
    ) async {
      final authProvider = AuthProvider(
        repository: AuthRepository(
          currentUserIdOverride: () => 'uid-1',
          fetchProfileOverride: () async => const OwnerProfile(
            id: 'uid-1',
            fullName: 'Budi Santoso',
            whatsapp: '081234567801',
          ),
        ),
      );

      await tester.pumpWidget(wrapHome(authProvider));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('owner_access_button')));
      await tester.pumpAndSettle();

      expect(find.text('Kelola Kos'), findsOneWidget);
      expect(find.text('Halo, Budi Santoso'), findsOneWidget);
    });
  });
}
