import 'package:flutter/material.dart';

class Result3Page extends StatefulWidget {
  final Map<String, dynamic> scanData;
  final VoidCallback onPreviousStep;
  final VoidCallback onNextStep;

  const Result3Page({
    Key? key,
    required this.scanData,
    required this.onPreviousStep,
    required this.onNextStep,
  }) : super(key: key);

  @override
  State<Result3Page> createState() => _Result3PageState();
}

class _Result3PageState extends State<Result3Page> {
  late String _selectedSize;

  // Standar rentang ukuran Uniqlo (dalam cm) sesuai SIZE_CHART_WOMEN & SIZE_CHART_MEN
  static const Map<String, Map<String, List<int>>> _uniqloWomenChart = {
    "XS": {
      "chest": [76, 82],
      "waist": [58, 64],
      "hips": [82, 88],
    },
    "S": {
      "chest": [82, 88],
      "waist": [64, 70],
      "hips": [88, 94],
    },
    "M": {
      "chest": [88, 94],
      "waist": [70, 76],
      "hips": [94, 100],
    },
    "L": {
      "chest": [94, 100],
      "waist": [76, 82],
      "hips": [100, 106],
    },
    "XL": {
      "chest": [100, 106],
      "waist": [82, 88],
      "hips": [106, 112],
    },
  };

  static const Map<String, Map<String, List<int>>> _uniqloMenChart = {
    "XS": {
      "chest": [76, 84],
      "waist": [64, 72],
      "hips": [80, 88],
    },
    "S": {
      "chest": [84, 92],
      "waist": [72, 80],
      "hips": [88, 96],
    },
    "M": {
      "chest": [92, 100],
      "waist": [80, 88],
      "hips": [96, 104],
    },
    "L": {
      "chest": [100, 108],
      "waist": [88, 96],
      "hips": [104, 112],
    },
    "XL": {
      "chest": [108, 116],
      "waist": [96, 104],
      "hips": [112, 120],
    },
  };

  @override
  void initState() {
    super.initState();
    _selectedSize = _getMainRecommendedSize();
  }

  bool _isMale() {
    final g = (widget.scanData['gender'] ?? "").toString().toLowerCase().trim();
    return (g.contains('male') && !g.contains('female')) ||
        g.contains('pria') ||
        g.contains('laki') ||
        g == 'm';
  }

  String _normalizeSize(dynamic rawValue, String fallback) {
    final raw = (rawValue ?? fallback).toString().toUpperCase().trim();
    if (["XS", "S", "M", "L", "XL"].contains(raw)) {
      return raw;
    }
    if (raw == "XXL" || raw == "XXXL") return "XL";
    return fallback;
  }

  /// Main Recommendation Size dari database (recommended_size)
  String _getMainRecommendedSize() {
    return _normalizeSize(
      widget.scanData['recommended_size'] ?? widget.scanData['top_size'],
      "M",
    );
  }

  /// Max Size (looser fit) dari kolom top_size
  String _getMaxFitSize() {
    return _normalizeSize(
      widget.scanData['top_size'],
      _getMainRecommendedSize(),
    );
  }

  /// Min Size (closer fit) dari kolom bottom_size
  String _getMinFitSize() {
    return _normalizeSize(
      widget.scanData['bottom_size'],
      _getMainRecommendedSize(),
    );
  }

  int _parseIntCm(dynamic raw, int fallback) {
    if (raw == null) return fallback;
    if (raw is num) return raw.round();
    return double.tryParse(raw.toString())?.round() ?? fallback;
  }

  /// Evaluasi kecocokan ukuran aktual user terhadap rentang size chart tanpa angka selisih
  Map<String, dynamic> _evaluateFit(int actualCm, List<int> range) {
    final int minVal = range[0];
    final int maxVal = range[1];

    if (actualCm < minVal) {
      final int diff = minVal - actualCm;
      return {
        "label": diff >= 5 ? "Loose fit" : "Relaxed fit",
        "isGood": false,
        "badgeBg": const Color(0xFFF4EAD8),
        "badgeText": const Color(0xFF8C5828),
        "dotColor": const Color(0xFF8C5828),
      };
    } else if (actualCm > maxVal) {
      final int diff = actualCm - maxVal;
      return {
        "label": diff >= 4 ? "Too tight" : "Slim fit",
        "isGood": false,
        "badgeBg": const Color(0xFFF6E3DE),
        "badgeText": const Color(0xFF9E4736),
        "dotColor": const Color(0xFF9E4736),
      };
    } else {
      return {
        "label": "Good fit",
        "isGood": true,
        "badgeBg": const Color(0xFFE5ECDD),
        "badgeText": const Color(0xFF4B6637),
        "dotColor": const Color(0xFF4B6637),
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isMale = _isMale();
    final chart = isMale ? _uniqloMenChart : _uniqloWomenChart;

    final String mainRecSize = _getMainRecommendedSize();
    final String maxSize = _getMaxFitSize(); // top_size = ukuran max (looser)
    final String minSize =
        _getMinFitSize(); // bottom_size = ukuran min (closer)

    // Angka asli dari hasil scan Supabase
    final int chestCm = _parseIntCm(widget.scanData['bust'], 88);
    final int waistCm = _parseIntCm(widget.scanData['waist'], 68);
    final int hipsCm = _parseIntCm(widget.scanData['hips'], 96);
    final String? dbWarning = widget.scanData['size_warning']?.toString();

    final selectedChart = chart[_selectedSize] ?? chart["M"]!;
    final List<int> chestRange = selectedChart["chest"]!;
    final List<int> waistRange = selectedChart["waist"]!;
    final List<int> hipsRange = selectedChart["hips"]!;

    final chestFit = _evaluateFit(chestCm, chestRange);
    final waistFit = _evaluateFit(waistCm, waistRange);
    final hipsFit = _evaluateFit(hipsCm, hipsRange);

    final bool allGood =
        (chestFit["isGood"] as bool) &&
        (waistFit["isGood"] as bool) &&
        (hipsFit["isGood"] as bool);

    // Skala bar visual (Chest: 72..120 cm, Waist: 54..108 cm, Hips: 76..124 cm)
    const double chestScaleMin = 72.0;
    const double chestScaleMax = 120.0;
    const double waistScaleMin = 54.0;
    const double waistScaleMax = 108.0;
    const double hipsScaleMin = 76.0;
    const double hipsScaleMax = 124.0;

    // Cek apakah ukuran melewati batas maksimum XL
    final List<int> xlChest = chart["XL"]!["chest"]!;
    final List<int> xlWaist = chart["XL"]!["waist"]!;
    final List<int> xlHips = chart["XL"]!["hips"]!;
    final bool exceedsXL =
        chestCm > xlChest[1] || waistCm > xlWaist[1] || hipsCm > xlHips[1];

    // Subjudul pada Hero Card
    final String fitRangeText = (minSize == maxSize)
        ? "Uniqlo ${isMale ? "Men's" : "Women's"} size chart • Best fit $mainRecSize"
        : "Uniqlo ${isMale ? "Men's" : "Women's"} size chart • Fit range $minSize – $maxSize";

    // Pesan dinamis pada banner bawah
    String summaryMessage;
    if (exceedsXL && _selectedSize == "XL") {
      summaryMessage = "Your measurements exceed the standard XL chart range. XL is the largest size in this scope—opt for stretch or relaxed-cut fabrics.";
    } else if (_selectedSize == mainRecSize &&
        dbWarning != null &&
        dbWarning.isNotEmpty) {
      summaryMessage = dbWarning;
    } else if (_selectedSize == minSize && minSize != mainRecSize) {
      summaryMessage =
          "Size $minSize is your minimum wearable size for a closer, body-hugging fit (Main recommendation: $mainRecSize).";
    } else if (_selectedSize == maxSize && maxSize != mainRecSize) {
      summaryMessage =
          "Size $maxSize is your maximum wearable size for a looser, more relaxed fit (Main recommendation: $mainRecSize).";
    } else if (allGood) {
      summaryMessage =
          "Size $_selectedSize matches your Chest ($chestCm cm), Waist ($waistCm cm), and Hips ($hipsCm cm) proportions.";
    } else {
      summaryMessage =
          "Recommended size is $mainRecSize (wearable range: $minSize for closer fit up to $maxSize for looser fit).";
    }

    // Ukuran yang bisa diklik: Main Recommendation, Min Size, dan Max Size
    final Set<String> clickableSizes = {mainRecSize, minSize, maxSize};

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- 1. HERO CARD: MAIN RECOMMENDED SIZE (PALING ATAS) ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFF241B15),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "MAIN RECOMMENDED SIZE",
                        style: TextStyle(
                          color: Color(0xFFD6B99B),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        fitRangeText,
                        style: const TextStyle(
                          color: Color(0xFFD5C9BC),
                          fontSize: 12.5,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Container(
                  width: 68,
                  height: 68,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F1E9),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    mainRecSize,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF241B15),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // --- 2. SIZE SELECTOR ROW (XS - XL) ---
          Row(
            children: ["XS", "S", "M", "L", "XL"].map((sz) {
              final bool isSelected = _selectedSize == sz;
              final bool isMainRec = sz == mainRecSize;
              final bool canTap = clickableSizes.contains(sz);

              String? subTag;
              if (sz == mainRecSize) {
                subTag = "BEST";
              } else if (sz == minSize && minSize != mainRecSize) {
                subTag = "MIN";
              } else if (sz == maxSize && maxSize != mainRecSize) {
                subTag = "MAX";
              }

              return Expanded(
                child: GestureDetector(
                  onTap: canTap
                      ? () => setState(() => _selectedSize = sz)
                      : null,
                  child: Opacity(
                    opacity: canTap ? 1.0 : 0.45,
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 58,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF241B15)
                            : const Color(0xFFEDE6DA),
                        borderRadius: BorderRadius.circular(14),
                        border: isMainRec && !isSelected
                            ? Border.all(
                                color: const Color(0xFFD2A66F),
                                width: 1.5,
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            sz,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? const Color(0xFFF6F1E9)
                                  : const Color(0xFF241B15),
                            ),
                          ),
                          if (subTag != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subTag,
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.4,
                                color: isMainRec
                                    ? const Color(0xFFD2A66F)
                                    : (isSelected
                                          ? const Color(0xFFD5C9BC)
                                          : const Color(0xFF756759)),
                              ),
                            ),
                          ],
                          if (isMainRec) ...[
                            const SizedBox(height: 2),
                            Container(
                              width: 5,
                              height: 5,
                              decoration: const BoxDecoration(
                                color: Color(0xFFD2A66F),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // --- 3. FIT CHECK CARD ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFCF9F5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5DDD0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Fit check • Size $_selectedSize",
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF241B15),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: Color(0xFF241B15),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          "You",
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF756759),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 14,
                          height: 5,
                          decoration: BoxDecoration(
                            color: const Color(0xFFD8C2A3),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          "Size range",
                          style: TextStyle(
                            fontSize: 11,
                            color: Color(0xFF756759),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(color: Color(0xFFE5DDD0), height: 24),

                _buildFitCheckRow(
                  label: "Chest",
                  actualCm: chestCm,
                  rangeMin: chestRange[0],
                  rangeMax: chestRange[1],
                  scaleMin: chestScaleMin,
                  scaleMax: chestScaleMax,
                  fitEval: chestFit,
                ),
                const SizedBox(height: 18),

                _buildFitCheckRow(
                  label: "Waist",
                  actualCm: waistCm,
                  rangeMin: waistRange[0],
                  rangeMax: waistRange[1],
                  scaleMin: waistScaleMin,
                  scaleMax: waistScaleMax,
                  fitEval: waistFit,
                ),
                const SizedBox(height: 18),

                _buildFitCheckRow(
                  label: "Hips",
                  actualCm: hipsCm,
                  rangeMin: hipsRange[0],
                  rangeMax: hipsRange[1],
                  scaleMin: hipsScaleMin,
                  scaleMax: hipsScaleMax,
                  fitEval: hipsFit,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // --- 4. FIT SUMMARY BANNER ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: allGood && !exceedsXL
                  ? const Color(0xFFE5ECDD)
                  : const Color(0xFFF4EAD8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  allGood && !exceedsXL
                      ? Icons.check_rounded
                      : Icons.info_outline_rounded,
                  color: allGood && !exceedsXL
                      ? const Color(0xFF4B6637)
                      : const Color(0xFF8C5828),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    summaryMessage,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: allGood && !exceedsXL
                          ? const Color(0xFF3E4A36)
                          : const Color(0xFF5C4632),
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // --- 5. BOTTOM NAVIGATION (BACK + GET STYLE TIPS) ---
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
                  child: ElevatedButton(
                    onPressed: widget.onNextStep,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF241B15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Get style tips",
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFF6F1E9),
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: Color(0xFFF6F1E9),
                        ),
                      ],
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

  Widget _buildFitCheckRow({
    required String label,
    required int actualCm,
    required int rangeMin,
    required int rangeMax,
    required double scaleMin,
    required double scaleMax,
    required Map<String, dynamic> fitEval,
  }) {
    final double totalSpan = scaleMax - scaleMin;
    final double normStart = ((rangeMin - scaleMin) / totalSpan).clamp(
      0.0,
      0.85,
    );
    final double normEnd = ((rangeMax - scaleMin) / totalSpan).clamp(
      normStart + 0.12,
      1.0,
    );
    final double normUser = ((actualCm - scaleMin) / totalSpan).clamp(
      0.03,
      0.97,
    );

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: "$label ",
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF241B15),
                    ),
                  ),
                  TextSpan(
                    text: "$actualCm cm",
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: Color(0xFF756759),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: fitEval["badgeBg"] as Color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                fitEval["label"] as String,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: fitEval["badgeText"] as Color,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final double w = constraints.maxWidth;
            final double rangeLeft = w * normStart;
            final double rangeWidth = w * (normEnd - normStart);
            final double dotLeft = ((w - 12) * normUser).clamp(0.0, w - 12);

            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 6,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE6DA),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                Positioned(
                  left: rangeLeft,
                  child: Container(
                    height: 6,
                    width: rangeWidth,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD8C2A3),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                Positioned(
                  left: dotLeft,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: fitEval["dotColor"] as Color,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
