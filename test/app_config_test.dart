import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/core/app_config.dart';

void main() {
  group('AppConfig', () {
    test('menerima URL HTTPS dan anon key yang valid', () {
      const config = AppConfig(
        url: 'https://demo-project.supabase.co',
        anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.anon',
      );

      expect(config.validate(), isNull);
      expect(config.isValid, isTrue);
    });

    test('menerima URL HTTP lokal dan anon key yang valid', () {
      const config = AppConfig(
        url: 'http://127.0.0.1:54321',
        anonKey: 'anon-local-key',
      );

      expect(config.validate(), isNull);
      expect(config.isValid, isTrue);
    });

    test('menolak URL kosong atau hanya spasi', () {
      const emptyConfig = AppConfig(url: '', anonKey: 'anon-key');
      const spaceConfig = AppConfig(url: '   ', anonKey: 'anon-key');

      expect(emptyConfig.isValid, isFalse);
      expect(emptyConfig.validate(), contains('SUPABASE_URL'));
      expect(spaceConfig.isValid, isFalse);
      expect(spaceConfig.validate(), contains('SUPABASE_URL'));
    });

    test('menolak URL tanpa host atau skema bukan http/https', () {
      const invalidScheme = AppConfig(
        url: 'ftp://demo.supabase.co',
        anonKey: 'anon-key',
      );
      const notAUrl = AppConfig(
        url: 'not-a-url',
        anonKey: 'anon-key',
      );
      const missingHost = AppConfig(
        url: 'https://',
        anonKey: 'anon-key',
      );

      expect(invalidScheme.isValid, isFalse);
      expect(invalidScheme.validate(), contains('tidak valid'));
      expect(notAUrl.isValid, isFalse);
      expect(notAUrl.validate(), contains('tidak valid'));
      expect(missingHost.isValid, isFalse);
      expect(missingHost.validate(), contains('tidak valid'));
    });

    test('menolak anon key kosong atau hanya spasi', () {
      const emptyKey = AppConfig(
        url: 'https://demo.supabase.co',
        anonKey: '',
      );
      const spaceKey = AppConfig(
        url: 'https://demo.supabase.co',
        anonKey: '   ',
      );

      expect(emptyKey.isValid, isFalse);
      expect(emptyKey.validate(), contains('SUPABASE_ANON_KEY'));
      expect(spaceKey.isValid, isFalse);
      expect(spaceKey.validate(), contains('SUPABASE_ANON_KEY'));
    });

    test('menolak service_role key di aplikasi klien', () {
      const serviceRoleConfig = AppConfig(
        url: 'https://demo.supabase.co',
        anonKey: 'sb_service_role_secret_token',
      );
      const upperCaseConfig = AppConfig(
        url: 'https://demo.supabase.co',
        anonKey: 'KEY_SERVICE_ROLE_ABC',
      );

      expect(serviceRoleConfig.isValid, isFalse);
      expect(serviceRoleConfig.validate(), contains('service_role'));
      expect(upperCaseConfig.isValid, isFalse);
      expect(upperCaseConfig.validate(), contains('service_role'));
    });

    test('fromEnvironment tanpa --dart-define menghasilkan string kosong dan tidak valid', () {
      const envConfig = AppConfig.fromEnvironment();

      expect(envConfig.url, isEmpty);
      expect(envConfig.anonKey, isEmpty);
      expect(envConfig.isValid, isFalse);
    });
  });
}
