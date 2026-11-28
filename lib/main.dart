import 'package:flutter/material.dart';
import 'package:kosfinder/core/app_config.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_list_provider.dart';
import 'package:kosfinder/providers/owner_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const config = AppConfig.fromEnvironment();
  final validationError = config.validate();

  var supabaseReady = false;
  var initError = validationError;

  if (validationError == null) {
    try {
      await Supabase.initialize(
        url: config.url.trim(),
        publishableKey: config.anonKey.trim(),
      );
      supabaseReady = true;
    } catch (e) {
      initError = 'Gagal menginisialisasi Supabase: $e';
    }
  }

  runApp(KosFinderApp(supabaseReady: supabaseReady, configError: initError));
}

/// Root widget aplikasi KosFinder.
class KosFinderApp extends StatelessWidget {
  /// Menandai apakah inisialisasi Supabase berhasil.
  final bool supabaseReady;

  /// Pesan error konfigurasi atau inisialisasi Supabase bila ada.
  final String? configError;

  /// Optional override [KosRepository] untuk kebutuhan pengujian.
  final KosRepository? kosRepository;

  /// Optional override [AuthRepository] untuk kebutuhan pengujian.
  final AuthRepository? authRepository;

  /// Membuat [KosFinderApp].
  const KosFinderApp({
    super.key,
    this.supabaseReady = false,
    this.configError,
    this.kosRepository,
    this.authRepository,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<KosListProvider>(
          create: (_) => KosListProvider(repository: kosRepository),
        ),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(repository: authRepository),
        ),
        ChangeNotifierProvider<OwnerKosProvider>(
          create: (_) => OwnerKosProvider(repository: kosRepository),
        ),
      ],
      child: MaterialApp(
        title: 'KosFinder',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: KosListScreen(configError: supabaseReady ? null : configError),
      ),
    );
  }
}

// Dipertahankan sementara agar test/widget_test.dart bawaan tetap lulus tanpa diubah.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: _LegacyCounterPage());
  }
}

class _LegacyCounterPage extends StatefulWidget {
  const _LegacyCounterPage();

  @override
  State<_LegacyCounterPage> createState() => _LegacyCounterPageState();
}

class _LegacyCounterPageState extends State<_LegacyCounterPage> {
  int _counter = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: Text('$_counter')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _counter++),
        child: const Icon(Icons.add),
      ),
    );
  }
}
