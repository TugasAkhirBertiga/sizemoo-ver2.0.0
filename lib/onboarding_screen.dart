import 'package:flutter/material.dart';
import 'login_page.dart'; // Import halaman login

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Data konten beserta path gambar masing-masing section
  final List onboardingData = [
    {
      "image": "assets/onboard_img/on_1.png",
      "title": "Just 1 Photo",
      "subtitle": "One full-body photo from the front, for women and men alike. No tape measure, no hassle.",
    },
    {
      "image": "assets/onboard_img/on_2.png",
      "title": "AI Measures Your Body",
      "subtitle":
          "Women: chest, waist, pelvis and hips. Men: chest, waist and pelvis.",
    },
    {
      "image": "assets/onboard_img/on_3.png",
      "title": "The Right Size & Outfit",
      "subtitle":
          "Get XS-XL size recommendations and complete outfits that suit your body shape.",
    },
  ];

  void _goToLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (context) => const LoginPage()),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Warna background krem hangat utama sesuai desain baru
      backgroundColor: const Color(0xFFF6F1E9),
      body: SafeArea(
        child: Column(
          children: [
            // --- HEADER (Indikator Halaman & Tombol Lewati) ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                      children: [
                        TextSpan(
                          text: "${_currentPage + 1}",
                          style: const TextStyle(color: Color(0xFF2B1E16)),
                        ),
                        TextSpan(
                          text: "/${onboardingData.length}",
                          style: const TextStyle(color: Color(0xFFA39585)),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _goToLogin,
                    child: const Text(
                      "Skip",
                      style: TextStyle(
                        color: Color(0xFF2B1E16),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // --- PAGEVIEW (Gambar & Teks) ---
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (value) {
                  setState(() {
                    _currentPage = value;
                  });
                },
                itemCount: onboardingData.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Container Ilustrasi Gambar Onboarding
                        Container(
                          width: double.infinity,
                          height: 310,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDE6DA), // Krem lebih gelap untuk card
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Image.asset(
                            onboardingData[index]["image"]!,
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Judul
                        Text(
                          onboardingData[index]["title"]!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF2B1E16), // Cokelat kopi gelap
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Sub-judul
                        Text(
                          onboardingData[index]["subtitle"]!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF756759), // Cokelat medium
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // --- DOT INDICATOR ---
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                onboardingData.length,
                (index) => buildDot(index, context),
              ),
            ),
            const SizedBox(height: 32),

            // --- FOOTER BUTTONS (Kembali, Lanjut, Mulai Sekarang) ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
              child: _currentPage == onboardingData.length - 1
                  // Tombol untuk Section ke-3 (Terakhir)
                  ? Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: OutlinedButton(
                            onPressed: () {
                              _pageController.previousPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: const BorderSide(color: Color(0xFFD9CFC1)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              "Back",
                              style: TextStyle(
                                color: Color(0xFF2B1E16),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton(
                            onPressed: _goToLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2B1E16), // Cokelat kopi gelap
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              "Get Started",
                              style: TextStyle(
                                color: Color(0xFFF6F1E9),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    )
                  // Tombol untuk Section 1 & 2
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: _currentPage == 0
                              ? null // Disable jika di halaman pertama
                              : () {
                                  _pageController.previousPage(
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeInOut,
                                  );
                                },
                          child: Text(
                            "Back",
                            style: TextStyle(
                              color: _currentPage == 0
                                  ? Colors.transparent // Sembunyikan teks di halaman 1
                                  : const Color(0xFFA39585), // Cokelat pudar
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            _pageController.nextPage(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeInOut,
                            );
                          },
                          child: const Text(
                            "Next",
                            style: TextStyle(
                              color: Color(0xFF8C5828), // Cokelat karamel/aksen
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget untuk membuat titik indikator
  Widget buildDot(int index, BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(right: 5),
      height: 8,
      width: _currentPage == index ? 24 : 8, // Melebar jika aktif
      decoration: BoxDecoration(
        color: _currentPage == index
            ? const Color(0xFF2B1E16) // Cokelat gelap jika aktif
            : const Color(0xFFD9CFC1), // Krem kecokelatan jika tidak aktif
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}