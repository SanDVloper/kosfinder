import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/about_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';

void main() {
  group('AboutScreen', () {
    test('developerIdentity menyimpan NIM dan Nama sesuai AGENTS.md', () {
      expect(
        AboutScreen.developerIdentity,
        '2415051019 - I Kadek Santa Buana Gotama',
      );
    });

    testWidgets(
      'menampilkan judul, versi, dan NIM serta Nama pengembang persis',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(home: AboutScreen()),
        );

        expect(find.text('Tentang Aplikasi'), findsOneWidget);
        expect(find.text('KosFinder'), findsOneWidget);
        expect(find.text('Versi 1.0.0'), findsOneWidget);
        expect(
          find.text('2415051019 - I Kadek Santa Buana Gotama'),
          findsOneWidget,
        );
      },
    );
  });

  group('Navigasi KosListScreen ke AboutScreen', () {
    testWidgets(
      'menekan tombol Tentang Aplikasi di AppBar membuka AboutScreen',
      (tester) async {
        final provider = KosListProvider(
          repository: KosRepository(
            fetchPublicRowsOverride: () async => <Map<String, dynamic>>[],
          ),
        );

        await tester.pumpWidget(
          ChangeNotifierProvider<KosListProvider>.value(
            value: provider,
            child: const MaterialApp(home: KosListScreen()),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Tentang Aplikasi'));
        await tester.pumpAndSettle();

        expect(find.text('Tentang Aplikasi'), findsOneWidget);
        expect(
          find.text('2415051019 - I Kadek Santa Buana Gotama'),
          findsOneWidget,
        );
      },
    );
  });
}
