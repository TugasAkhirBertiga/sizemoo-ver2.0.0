import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'camera_page.dart';

class ScanPreparationPage extends StatefulWidget {
  const ScanPreparationPage({Key? key}) : super(key: key);

  @override
  State<ScanPreparationPage> createState() => _ScanPreparationPageState();
}

class _ScanPreparationPageState extends State<ScanPreparationPage> {
  final PageController _pageController = PageController(initialPage: 0);
  int _currentPage = 0;

  String _selectedGender = "Female";
  final TextEditingController _heightController = TextEditingController(
    text: "165",
  );
  // Controller baru untuk berat badan (opsional, dikosongkan secara default)
  final TextEditingController _weightController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  double? _parseOptionalWeight() {
    final trimmed = _weightController.text.trim();
    if (trimmed.isEmpty) return null;
    return double.tryParse(trimmed);
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      if (!mounted) return;

      final double height = double.tryParse(_heightController.text) ?? 165.0;
      final double? weight = _parseOptionalWeight();

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CameraPage(
            gender: _selectedGender,
            height: height,
            weight: weight,
            initialImagePath: image.path,
          ),
        ),
      );
    }
  }

  void _nextPage() {
    if (_currentPage < 2) {
      _pageController.animateToPage(
        _currentPage + 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.animateToPage(
        _currentPage - 1,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E9),
      body: SafeArea(
        child: Column(
          children: [
            // --- HEADER ---
            Padding(
              padding: const EdgeInsets.fromLTRB(24.0, 24.0, 24.0, 16.0),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFFCF9F5),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5DDD0)),
                        ),
                        child: IconButton(
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: Color(0xFF2B1E16),
                          ),
                          onPressed: _previousPage,
                        ),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            "Step ${_currentPage + 1} of 3",
                            style: const TextStyle(
                              color: Color(0xFF8C5828),
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _buildProgressBarIndicator(0),
                      const SizedBox(width: 8),
                      _buildProgressBarIndicator(1),
                      const SizedBox(width: 8),
                      _buildProgressBarIndicator(2),
                    ],
                  ),
                ],
              ),
            ),

            // --- PAGE VIEW CONTENT ---
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (int page) {
                  setState(() {
                    _currentPage = page;
                  });
                },
                children: [
                  _buildSlide1Gender(),
                  _buildSlide2HeightAndWeight(),
                  _buildSlide3Preparation(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlide1Gender() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Choose your gender",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF2B1E16),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "This sets the size chart (Women/Men), the body shape rules, and the camera body guide.",
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF756759),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 32),
          _buildGenderCardFullWidth(
            title: "Female",
            subtitle: "Women's size chart XS–XL. 7 body shape categories.",
            icon: Icons.female_rounded,
            isSelected: _selectedGender == "Female",
            onTap: () => setState(() => _selectedGender = "Female"),
          ),
          const SizedBox(height: 16),
          _buildGenderCardFullWidth(
            title: "Male",
            subtitle: "Men's size chart XS–XL. 5 body shape categories.",
            icon: Icons.male_rounded,
            isSelected: _selectedGender == "Male",
            onTap: () => setState(() => _selectedGender = "Male"),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEDE6DA),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, color: Color(0xFF756759), size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Your photo is processed on your phone. Nothing is sent to a public server.",
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF756759),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          _buildNextButton("Next", _nextPage),
        ],
      ),
    );
  }

  Widget _buildSlide2HeightAndWeight() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Body Measurements",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF2B1E16),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Your height is used as a scale to convert pixel distance into centimeters.",
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF756759),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 32),

          // --- INPUT TINGGI BADAN ---
          const Text(
            "Your height (cm)",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF8C5828),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _heightController,
            keyboardType: TextInputType.number,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2B1E16),
            ),
            decoration: InputDecoration(
              hintText: "e.g. 165",
              hintStyle: const TextStyle(color: Color(0xFFA39585)),
              suffixText: "cm",
              suffixStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF2B1E16),
              ),
              filled: true,
              fillColor: const Color(0xFFFCF9F5),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF2B1E16),
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF2B1E16),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF8C5828),
                  width: 2,
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          // --- INPUT BERAT BADAN (OPSIONAL) ---
          Row(
            children: [
              const Text(
                "Your weight (kg)",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF8C5828),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE6DA),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  "Optional",
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF756759),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF2B1E16),
            ),
            decoration: InputDecoration(
              hintText: "e.g. 58",
              hintStyle: const TextStyle(
                color: Color(0xFFA39585),
                fontWeight: FontWeight.normal,
              ),
              suffixText: "kg",
              suffixStyle: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF2B1E16),
              ),
              filled: true,
              fillColor: const Color(0xFFFCF9F5),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE5DDD0),
                  width: 1.5,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFFE5DDD0),
                  width: 1.5,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: Color(0xFF8C5828),
                  width: 2,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            "Helps refine body circumference estimates (you can leave this blank).",
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF756759),
            ),
          ),

          const SizedBox(height: 40),
          _buildNextButton("Next", _nextPage),
        ],
      ),
    );
  }

  Widget _buildSlide3Preparation() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Prepare your photo",
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: Color(0xFF2B1E16),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFCF9F5),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE5DDD0)),
            ),
            child: Column(
              children: [
                _buildTipItem(
                  Icons.accessibility_new,
                  "Stand straight, facing the camera",
                  "Arms slightly open, feet shoulder-width apart",
                ),
                const Divider(color: Color(0xFFE5DDD0), height: 24),
                _buildTipItem(
                  Icons.compare_arrows_rounded,
                  "2–3 meters away",
                  "Camera at waist level, whole body in frame",
                ),
                const Divider(color: Color(0xFFE5DDD0), height: 24),
                _buildTipItem(
                  Icons.checkroom,
                  "Wear fitted clothes",
                  "Loose or layered clothing lowers accuracy",
                ),
                const Divider(color: Color(0xFFE5DDD0), height: 24),
                _buildTipItem(
                  Icons.wb_sunny_outlined,
                  "Bright light, plain background",
                  "Avoid dark rooms and busy backgrounds",
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEDE6DA),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, color: Color(0xFF8C5828), size: 20),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Your photo is processed on your phone. Nothing is sent to a public server.",
                    style: TextStyle(fontSize: 11, color: Color(0xFF2B1E16)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: () {
                final double height =
                    double.tryParse(_heightController.text) ?? 165.0;
                final double? weight = _parseOptionalWeight();

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => CameraPage(
                      gender: _selectedGender,
                      height: height,
                      // weight: weight, // Aktifkan parameter ini jika CameraPage sudah menerima weight
                    ),
                  ),
                );
              },
              icon: const Icon(
                Icons.camera_alt_outlined,
                color: Color(0xFFF6F1E9),
              ),
              label: const Text(
                "Open Camera",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFF6F1E9),
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2B1E16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              onPressed: _pickImage,
              icon: const Icon(
                Icons.photo_library_outlined,
                color: Color(0xFF2B1E16),
              ),
              label: const Text(
                "Upload from Gallery (JPG/PNG)",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B1E16),
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFCF9F5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                side: const BorderSide(color: Color(0xFFE5DDD0), width: 1.5),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBarIndicator(int slideIndex) {
    bool isCompletedOrActive = _currentPage >= slideIndex;
    return Expanded(
      child: Container(
        height: 4,
        decoration: BoxDecoration(
          color: isCompletedOrActive
              ? const Color(0xFF2B1E16)
              : const Color(0xFFDDD1BE),
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }

  Widget _buildGenderCardFullWidth({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFCF9F5),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF2B1E16)
                : const Color(0xFFE5DDD0),
            width: isSelected ? 1.8 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF2B1E16)
                    : const Color(0xFFEDE6DA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected
                    ? const Color(0xFFF6F1E9)
                    : const Color(0xFF8C5828),
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B1E16),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF756759),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.check_circle : Icons.circle_outlined,
              color: isSelected
                  ? const Color(0xFF2B1E16)
                  : const Color(0xFFD9CFC1),
              size: 28,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextButton(String label, VoidCallback onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2B1E16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFFF6F1E9),
          ),
        ),
      ),
    );
  }

  Widget _buildTipItem(IconData icon, String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFEDE6DA),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: const Color(0xFF8C5828), size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B1E16),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: Color(0xFF756759)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}