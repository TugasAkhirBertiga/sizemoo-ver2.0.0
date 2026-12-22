import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main_navigation.dart';

class StylePage extends StatefulWidget {
  const StylePage({Key? key}) : super(key: key);

  @override
  State<StylePage> createState() => _StylePageState();
}

class _StylePageState extends State<StylePage> {
  String _selectedFilter = "All";
  Map<String, dynamic>? _userData;
  List<Map<String, dynamic>> _recommendations = [];
  bool _isLoading = true;

  final List<String> _categories = [
    "All",
    "Casual",
    "Work",
    "Formal",
    "Weekend",
  ];

  @override
  void initState() {
    super.initState();
    _fetchStyleData();
  }

  String _normalizeGenderForDb(String rawGender) {
    final g = rawGender.toLowerCase().trim();
    if (g == 'pria' || g == 'male' || g == 'laki-laki') {
      return 'male';
    }
    return 'female';
  }

  String _normalizeBodyShape(String rawShape) {
    final lower = rawShape.toLowerCase().trim();
    if (lower.contains('inverted')) return 'Inverted Triangle';
    if (lower.contains('hourglass')) return 'Hourglass';
    if (lower.contains('rectangle')) return 'Rectangle';
    if (lower.contains('pear')) return 'Pear';
    if (lower.contains('apple')) return 'Apple';
    if (lower.contains('trapezoid')) return 'Trapezoid';
    if (lower.contains('oval')) return 'Oval';
    if (lower.contains('triangle')) return 'Triangle';
    return rawShape;
  }

  Future<void> _fetchStyleData() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user != null) {
        final scanData = await supabase
            .from('scan_history')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();

        if (scanData != null) {
          final String normalizedShape =
              _normalizeBodyShape(scanData['body_shape'] ?? 'Hourglass');
          final String normalizedGender =
              _normalizeGenderForDb(scanData['gender'] ?? 'female');

          final styleReq = await supabase
              .from('style_recommendations')
              .select()
              .eq('gender', normalizedGender)
              .ilike('body_shape', normalizedShape);

          final List<Map<String, dynamic>> rawList =
              List<Map<String, dynamic>>.from(styleReq);

          const categoryOrder = {
            'Casual': 1,
            'Work': 2,
            'Formal': 3,
            'Weekend': 4,
          };
          rawList.sort((a, b) {
            final orderA = categoryOrder[a['category']] ?? 99;
            final orderB = categoryOrder[b['category']] ?? 99;
            return orderA.compareTo(orderB);
          });

          if (mounted) {
            setState(() {
              _userData = scanData;
              _recommendations = rawList;
            });
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching style data: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filteredRecommendations {
    if (_selectedFilter == "All") {
      return _recommendations;
    }
    return _recommendations
        .where((item) =>
            (item['category'] ?? '').toString().toLowerCase() ==
            _selectedFilter.toLowerCase())
        .toList();
  }

  String _getShapeSubtitle(String bodyShape) {
    switch (bodyShape.toLowerCase()) {
      case 'hourglass':
        return "Your proportions are balanced. Choose outfits that highlight your waist.";
      case 'pear':
        return "Draw attention upward and balance your hip line with structured tops.";
      case 'inverted triangle':
        return "Soften your shoulder line and add volume to your lower silhouette.";
      case 'rectangle':
        return "Create waist definition and add dimension to your upper and lower frame.";
      case 'apple':
        return "Elongate your torso with V-necklines and structured open layers.";
      case 'trapezoid':
        return "Your athletic proportions suit clean, tailored fits that follow your frame.";
      case 'triangle':
        return "Add structure to your shoulders for a balanced, sharp upper silhouette.";
      case 'oval':
        return "Opt for vertical lines and tailored layers that streamline your midsection.";
      default:
        return "Choose tailored silhouettes that highlight your best natural proportions.";
    }
  }

  String _getStylingTip(String bodyShape, String? bodyRatio) {
    final ratioLower = (bodyRatio ?? '').toLowerCase();
    String torsoNote = "";
    if (ratioLower.contains('short')) {
      torsoNote =
          " With a shorter torso, untucked or V-neck tops help lengthen your upper frame.";
    } else if (ratioLower.contains('long')) {
      torsoNote =
          " With a longer torso, high-waist bottoms help balance and elongate your legs.";
    }

    switch (bodyShape.toLowerCase()) {
      case 'hourglass':
        return "Wear a belt at your narrowest waist point and choose fabrics that follow your curves.$torsoNote";
      case 'pear':
        return "Pair bright or detailed tops with dark, straight or wide-leg bottoms to balance proportions.$torsoNote";
      case 'inverted triangle':
        return "Keep necklines open with V-cuts and choose relaxed or pleated trousers for visual balance.$torsoNote";
      case 'rectangle':
        return "Use belted blazers, tucked-in tops, or layered textures to create natural waist curves.$torsoNote";
      case 'apple':
        return "Choose draping fabrics and single-breasted layers worn open to create a clean vertical line.$torsoNote";
      default:
        return "Focus on clean shoulder seams and well-fitted lengths for an effortless silhouette.$torsoNote";
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF6F1E9),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF241B15)),
        ),
      );
    }

    final String bodyShape =
        _normalizeBodyShape(_userData?['body_shape'] ?? 'Hourglass');
    final String bodyRatio = _userData?['body_ratio']?.toString() ?? '';
    final String recSize =
        (_userData?['recommended_size'] ?? _userData?['top_size'] ?? 'M')
            .toString()
            .toUpperCase();

    final displayedItems = _filteredRecommendations;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- 1. HEADER ---
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const MainNavigation(initialIndex: 1),
                        ),
                        (route) => false,
                      );
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCF9F5),
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFE5DDD0)),
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 16,
                        color: Color(0xFF241B15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      "Outfit Recommendations",
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF241B15),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // --- 2. SUMMARY BANNER ---
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE4D7),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCF9F5),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.hourglass_empty_rounded,
                        color: Color(0xFF241B15),
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "For $bodyShape shape • size $recSize",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF241B15),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _getShapeSubtitle(bodyShape),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF756759),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // --- 3. CATEGORY FILTER CHIPS ---
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((cat) {
                    final bool isSelected = _selectedFilter == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () => setState(() => _selectedFilter = cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFF241B15)
                                : const Color(0xFFFCF9F5),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: isSelected
                                  ? const Color(0xFF241B15)
                                  : const Color(0xFFE5DDD0),
                            ),
                          ),
                          child: Text(
                            cat,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: isSelected
                                  ? const Color(0xFFF6F1E9)
                                  : const Color(0xFF241B15),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),

              // --- 4. SUBTITLE NOTE ---
              const Text(
                "Each outfit is complete: top, bottom, footwear, and accessories tailored to your body shape.",
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF756759),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),

              // --- 5. OUTFIT CARDS LIST ---
              if (displayedItems.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCF9F5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFE5DDD0)),
                  ),
                  child: const Center(
                    child: Text(
                      "No outfit recommendations available for this category yet.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF756759),
                      ),
                    ),
                  ),
                )
              else
                Column(
                  children: displayedItems.map((outfit) {
                    return _buildOutfitCard(outfit: outfit);
                  }).toList(),
                ),
              const SizedBox(height: 8),

              // --- 6. STYLING TIP CARD (BOTTOM) ---
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCF9F5),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE5DDD0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Styling tip",
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF241B15),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _getStylingTip(bodyShape, bodyRatio),
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF756759),
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOutfitCard({required Map<String, dynamic> outfit}) {
    final String category = outfit['category']?.toString() ?? 'Casual';
    final String title = outfit['title']?.toString() ?? '';
    final String description = outfit['description']?.toString() ?? '';
    final String? picUrl = outfit['pic']?.toString();
    final List<String> items = outfit['items'] is List
        ? List<String>.from(outfit['items'])
        : <String>[];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFCF9F5),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE5DDD0)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // --- SISI KIRI: GAMBAR ILUSTRASI OUTFIT (pic) ---
            Container(
              width: 112,
              decoration: BoxDecoration(
                color: const Color(0xFFEAE0D1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: (picUrl != null && picUrl.isNotEmpty)
                    ? Image.network(
                        picUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF8C5828),
                              ),
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) => const Center(
                          child: Icon(
                            Icons.checkroom_rounded,
                            size: 48,
                            color: Color(0xFF8C5828),
                          ),
                        ),
                      )
                    : const Center(
                        child: Icon(
                          Icons.checkroom_rounded,
                          size: 48,
                          color: Color(0xFF8C5828),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 14),

            // --- SISI KANAN: DETAIL OUTFIT (TANPA SIZE BADGE & TANPA YES/NO) ---
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Badge Kategori
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE4D7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      category,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF8C5828),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Judul Outfit
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF241B15),
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // List Item Pakaian
                  ...items.map((itemText) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: Color(0xFFA68663),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              itemText,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF241B15),
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  const SizedBox(height: 6),

                  // Deskripsi Alasan
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF756759),
                      height: 1.35,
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
}