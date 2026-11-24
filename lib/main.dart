import 'package:flutter/material.dart';
import 'package:kosfinder/core/app_config.dart';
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

  runApp(MyApp(supabaseReady: supabaseReady, configError: initError));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.supabaseReady = false, this.configError});

  final bool supabaseReady;
  final String? configError;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KosFinder',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: MyHomePage(
        title: 'KosFinder',
        supabaseReady: supabaseReady,
        configError: configError,
      ),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({
    super.key,
    required this.title,
    this.supabaseReady = false,
    this.configError,
  });

  final String title;
  final bool supabaseReady;
  final String? configError;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final statusText = widget.supabaseReady
        ? 'Supabase terhubung'
        : (widget.configError ?? 'Konfigurasi Supabase belum diisi.');

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                statusText,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 16),
              Text(
                '$_counter',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ),
    );
  }
}
