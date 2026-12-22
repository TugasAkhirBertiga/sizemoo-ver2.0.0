import 'package:flutter/material.dart';

import 'dart:async';

import 'onboarding_screen.dart'; // Import halaman onboarding

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    // Mengatur durasi efek fade-in dari samar ke penuh (2.5 detik)
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    );

    // Animasi opacity dari 0.0 (faded) ke 1.0 (full)
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeIn),
    );

    // Memulai animasi fade-in satu kali
    _animationController.forward();

    // Durasi total splash screen tetap 5 detik sebelum pindah ke OnboardingScreen
    Timer(const Duration(seconds: 5), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const OnboardingScreen()),
        );
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Mengambil 75% dari lebar layar agar ukuran logo besar dan proporsional
    final double logoSize = MediaQuery.of(context).size.width * 0.75;

    return Scaffold(
      backgroundColor: const Color(0xFFF4EFE6),
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Image.asset(
            'assets/logos/logo_square_nobg.png',
            width: logoSize,
            height: logoSize,
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}
