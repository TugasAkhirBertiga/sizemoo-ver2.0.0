import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main_navigation.dart';
import 'scan_preparation_page.dart';

class Result4Page extends StatefulWidget {
  final Map<String, dynamic> scanData;
  final VoidCallback onPreviousStep;

  const Result4Page({
    Key? key,
    required this.scanData,
    required this.onPreviousStep,
  }) : super(key: key);

  @override
  State<Result4Page> createState() => _Result4PageState();
}

class _Result4PageState extends State<Result4Page> {
  bool _isWearMoreSelected = true;

  List<String> _dosList = [];
  List<String> _dontsList = [];
  bool _isLoadingGuidelines = true;

  String? _randomOutfitImageUrl;
  int _outfitCount = 4;
  bool _isLoadingOutfit = true;

  // Fallback guidelines jika assets/data/guidelines.json gagal dimuat
  static const Map<String, Map<String, List<String>>> _fallbackGuidelines = {
    'female_hourglass': {
      'dos': [
        'Wrap tops, V-necks, and sweetheart necklines that frame your upper body',
        'Belted jackets, fitted blazers, and tailored silhouettes that define your waist',
        'High-waisted trousers, pencil skirts, and A-line dresses that follow your curves',
      ],
      'donts': [
        'Shapeless, boxy oversized tops that hide your natural waist definition',
        'Drop-waist dresses or overly stiff fabrics that add bulk around the midsection',
      ],
    },
    'female_pear': {
      'dos': [
        'Structured shoulders, boat necks, and detailed tops to balance hip width',
        'A-line skirts, wide-leg trousers, and dark-wash straight bottoms',
        'Cropped jackets or waist-length layers that end above the widest hip point',
      ],
      'donts': [
        'Tight mini skirts or skinny bottoms paired with plain, clingy tops',
        'Heavy hip pockets, cargo details, or horizontal stripes across the hips',
      ],
    },
    'female_rectangle': {
      'dos': [
        'Peplum tops, belted blazers, and wrap dresses to create waist curves',
        'Ruffles, layered textures, and structured shoulders for upper/lower dimension',
        'High-rise pleated trousers and flared skirts to add shape',
      ],
      'donts': [
        'Straight shift dresses with zero waist shaping',
        'Boxy, unstructured tees worn untucked with straight-cut pants',
      ],
    },
    'female_invertedtri': {
      'dos': [
        'V-necklines, scoop necks, and raglan sleeves to soften broad shoulders',
        'A-line skirts, wide-leg pants, and pleated trousers to add lower volume',
        'Darker tones on top paired with lighter or patterned bottoms',
      ],
      'donts': [
        'Shoulder pads, puff sleeves, and wide boat-neck tops',
        'Ultra-skinny bottoms that exaggerate upper-body width',
      ],
    },
    'female_apple': {
      'dos': [
        'Empire-waist tops, V-necks, and flowing fabrics that skim the midsection',
        'Open single-breasted blazers and longline cardigans for vertical lines',
        'Straight-leg or bootcut trousers that showcase your legs',
      ],
      'donts': [
        'Tight clingy fabrics or thick belts directly around the midsection',
        'High-neck boxy tops that shorten the torso',
      ],
    },
    'male_rectangle': {
      'dos': [
        'Structured blazers and layered overshirts to add shoulder width',
        'Crew-neck tees, textured knits, and slim-straight trousers',
        'Horizontal chest details or subtle layering to build upper dimension',
      ],
      'donts': [
        'Overly baggy, shapeless silhouettes that make your frame look flat',
        'Ultra-skinny jeans that emphasize a straight, narrow torso',
      ],
    },
    'male_triangle': {
      'dos': [
        'Structured jackets, padded shoulders, and patterned shirts on top',
        'Dark, straight-cut trousers that create a clean vertical line',
        'Vertical stripes and tailored layers worn open',
      ],
      'donts': [
        'Tight-fitting polo shirts or clingy knits around the midsection',
        'Tapered skinny pants that highlight hip width',
      ],
    },
    'male_invertedtri': {
      'dos': [
        'V-neck sweaters, relaxed button-downs, and clean slim-fit shirts',
        'Straight-leg chinos, pleated trousers, and relaxed denim for leg balance',
        'Subtle details or lighter tones on your lower half',
      ],
      'donts': [
        'Heavy shoulder padding or wide horizontal chest stripes',
        'Super-skinny jeans that make your upper body look top-heavy',
      ],
    },
    'male_oval': {
      'dos': [
        'Vertical stripes, dark monochrome layers, and open structured jackets',
        'Tailored straight-fit trousers with a clean break at the ankle',
        'V-neck and spread-collar shirts that elongate the neckline',
      ],
      'donts': [
        'Tight, stretchy fabrics or bright horizontal stripes across the torso',
        'Low-rise pants that sit under the midsection',
      ],
    },
    'male_trapezoid': {
      'dos': [
        'Tailored shirts, fitted blazers, and clean crew-neck or polo tops',
        'Slim-straight trousers and well-proportioned chinos',
        'Classic layered outfits that follow your natural V-taper',
      ],
      'donts': [
        'Overly oversized streetwear that hides your balanced athletic build',
        'Ill-fitting, overly tight compression tops',
      ],
    },
  };

  @override
  void initState() {
    super.initState();
    _loadGuidelinesFromJson();
    _fetchRandomOutfitFromSupabase();
  }

  bool _isMale() {
    final g = (widget.scanData['gender'] ?? "").toString().toLowerCase();
    return (g.contains('male') && !g.contains('female')) || g.contains('pria');
  }

  String _normalizeBodyShape(String raw) {
    final lower = raw.toLowerCase().trim();
    if (lower.contains('inverted')) return 'Inverted Triangle';
    if (lower.contains('hourglass')) return 'Hourglass';
    if (lower.contains('rectangle')) return 'Rectangle';
    if (lower.contains('pear')) return 'Pear';
    if (lower.contains('apple')) return 'Apple';
    if (lower.contains('trapezoid')) return 'Trapezoid';
    if (lower.contains('oval')) return 'Oval';
    if (lower.contains('triangle')) return 'Triangle';
    return raw;
  }

  String _shapeSlug(String raw) {
    final clean = raw.toLowerCase().trim().replaceAll(' ', '');
    if (clean.contains('inverted')) return 'invertedtri';
    return clean;
  }

  /// 1. Ambil Do & Don't dari assets/data/guidelines.json (dengan fallback)
  Future<void> _loadGuidelinesFromJson() async {
    final String targetGender = _isMale() ? 'male' : 'female';
    final String normalizedShape = _normalizeBodyShape(
      widget.scanData['body_shape'] ?? 'Hourglass',
    );
    final String targetShapeLower = normalizedShape.toLowerCase();

    try {
      final rawJson = await rootBundle.loadString(
        'assets/data/guidelines.json',
      );
      final List<dynamic> list = json.decode(rawJson);

      final int idx = list.indexWhere(
        (item) =>
            item['gender'].toString().toLowerCase() == targetGender &&
            item['body_shape'].toString().toLowerCase() == targetShapeLower,
      );

      if (mounted && idx >= 0) {
        final matched = list[idx];
        setState(() {
          _dosList = List<String>.from(matched['dos'] ?? []);
          _dontsList = List<String>.from(matched['donts'] ?? []);
          _isLoadingGuidelines = false;
        });
        return;
      }
    } catch (e) {
      debugPrint("Error loading guidelines.json, using fallback: $e");
    }

    // Gunakan fallback jika file JSON tidak ditemukan atau tidak ada kecocokan
    final String fallbackKey = '${targetGender}_${_shapeSlug(normalizedShape)}';
    final fallbackData =
        _fallbackGuidelines[fallbackKey] ??
        _fallbackGuidelines['${targetGender}_rectangle']!;

    if (mounted) {
      setState(() {
        _dosList = List<String>.from(fallbackData['dos'] ?? []);
        _dontsList = List<String>.from(fallbackData['donts'] ?? []);
        _isLoadingGuidelines = false;
      });
    }
  }

  /// 2. Ambil gambar outfit secara RANDOM dari tabel style_recommendations (kolom `pic`)
  Future<void> _fetchRandomOutfitFromSupabase() async {
    try {
      final supabase = Supabase.instance.client;
      final String shape = _normalizeBodyShape(
        widget.scanData['body_shape'] ?? 'Hourglass',
      );
      final String gender = _isMale() ? 'male' : 'female';

      final response = await supabase
          .from('style_recommendations')
          .select('pic')
          .eq('gender', gender)
          .ilike('body_shape', shape);

      final List rows = List.from(response);

      if (mounted && rows.isNotEmpty) {
        final validImages = rows
            .map((r) => r['pic']?.toString() ?? '')
            .where((url) => url.isNotEmpty)
            .toList();

        setState(() {
          _outfitCount = rows.length;
          if (validImages.isNotEmpty) {
            final randomIdx = Random().nextInt(validImages.length);
            _randomOutfitImageUrl = validImages[randomIdx];
          }
        });
      }
    } catch (e) {
      debugPrint("Error fetching random outfit from Supabase: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingOutfit = false;
        });
      }
    }
  }

  void _goToStyleTabWithNavbar() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const MainNavigation(initialIndex: 2)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final String bodyShapeDisplay = _normalizeBodyShape(
      widget.scanData['body_shape'] ?? 'Hourglass',
    );
    final List<String> activeTips = _isWearMoreSelected ? _dosList : _dontsList;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- 1. DRESSING A <BODY SHAPE> CARD (DO / DON'T) ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFCF9F5),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE5DDD0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE6DA),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_outlined,
                        color: Color(0xFF8C5828),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Dressing a $bodyShapeDisplay",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF241B15),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            "What flatters your proportions",
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF756759),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Toggle Tab: Wear more vs Skip
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE6DA),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _isWearMoreSelected = true),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _isWearMoreSelected
                                  ? const Color(0xFFFCF9F5)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(11),
                              boxShadow: _isWearMoreSelected
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Text(
                              "Wear more",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: _isWearMoreSelected
                                    ? const Color(0xFF241B15)
                                    : const Color(0xFF756759),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _isWearMoreSelected = false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: !_isWearMoreSelected
                                  ? const Color(0xFFFCF9F5)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(11),
                              boxShadow: !_isWearMoreSelected
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Text(
                              "Skip",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: !_isWearMoreSelected
                                    ? const Color(0xFF241B15)
                                    : const Color(0xFF756759),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                if (_isLoadingGuidelines)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: CircularProgressIndicator(
                        color: Color(0xFF241B15),
                        strokeWidth: 2.5,
                      ),
                    ),
                  )
                else
                  Column(
                    children: activeTips.map((tip) {
                      return Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: _isWearMoreSelected
                              ? const Color(0xFFEBF0E6)
                              : const Color(0xFFF5EAE6),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: _isWearMoreSelected
                                    ? const Color(0xFF4B6637)
                                    : const Color(0xFF9E4736),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _isWearMoreSelected
                                    ? Icons.check_rounded
                                    : Icons.close_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                tip,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF241B15),
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // --- 2. PICKED FOR YOU CARD (RANDOM IMAGE FROM SUPABASE) ---
          GestureDetector(
            onTap: _goToStyleTabWithNavbar,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEDE4D7),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Container(
                    width: 78,
                    height: 98,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFCF9F5),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: _isLoadingOutfit
                          ? const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF8C5828),
                                ),
                              ),
                            )
                          : (_randomOutfitImageUrl != null &&
                                _randomOutfitImageUrl!.isNotEmpty)
                          ? Image.network(
                              _randomOutfitImageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.checkroom_rounded,
                                size: 40,
                                color: Color(0xFF8C5828),
                              ),
                            )
                          : const Icon(
                              Icons.checkroom_rounded,
                              size: 40,
                              color: Color(0xFF8C5828),
                            ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "PICKED FOR YOU",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF8C5828),
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "$_outfitCount complete outfits in your size",
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF241B15),
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          "Casual, work, formal and weekend",
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF756759),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFF241B15),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      color: Color(0xFFF6F1E9),
                      size: 18,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // --- 3. SAVE RESULT & RESCAN BUTTONS ---
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("Result saved to your history!"),
                          backgroundColor: Color(0xFF241B15),
                        ),
                      );
                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const MainNavigation(initialIndex: 3),
                        ),
                        (route) => false,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFFCF9F5),
                      side: const BorderSide(color: Color(0xFFE5DDD0)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      "Save result",
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF241B15),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ScanPreparationPage(),
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 17,
                      color: Color(0xFF8C5828),
                    ),
                    label: const Text(
                      "Rescan",
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF8C5828),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: const Color(0xFFFCF9F5),
                      side: const BorderSide(color: Color(0xFFE5DDD0)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // --- 4. BOTTOM NAVIGATION (BACK + VIEW OUTFIT RECOMMENDATIONS) ---
          Row(
            children: [
              GestureDetector(
                onTap: widget.onPreviousStep,
                child: Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFCF9F5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE5DDD0)),
                  ),
                  child: const Icon(
                    Icons.arrow_back_rounded,
                    color: Color(0xFF241B15),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _goToStyleTabWithNavbar,
                    icon: const Icon(
                      Icons.checkroom_outlined,
                      color: Color(0xFFF6F1E9),
                      size: 20,
                    ),
                    label: const Text(
                      "View Outfit Recommendations",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFF6F1E9),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF241B15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
