import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Import dotenv

import 'splash_screen.dart';
import 'reset_password.dart'; // Import halaman buat password baru

class AuthRedirectListener extends StatefulWidget {
  final Widget child;
  const AuthRedirectListener({Key? key, required this.child}) : super(key: key);

  @override
  State<AuthRedirectListener> createState() => _AuthRedirectListenerState();
}

class _AuthRedirectListenerState extends State<AuthRedirectListener> {
  @override
  void initState() {
    super.initState();

    // Mendengarkan event dari Supabase saat link email diklik
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final AuthChangeEvent event = data.event;
      if (event == AuthChangeEvent.passwordRecovery) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ResetPasswordPage()),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
Future<void> main() async {
  // Pastikan binding Flutter sudah siap sebelum menjalankan kode async
  WidgetsFlutterBinding.ensureInitialized();

  // Load file .env yang berisi kredensial
  await dotenv.load(fileName: ".env");

  // Inisialisasi Supabase menggunakan data dari .env
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sizemoo',
      theme: ThemeData(
        primaryColor: const Color(0xFFAC3B74),
        scaffoldBackgroundColor: const Color(0xFFFCF7F9),
        fontFamily: 'Inter',
      ),
      home: const SplashScreen(),
    );
  }
}
