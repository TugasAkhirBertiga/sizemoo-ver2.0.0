import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

class Result1Page extends StatefulWidget {
  final Map<String, dynamic> scanData;
  final VoidCallback onNextStep;

  const Result1Page({
    Key? key,
    required this.scanData,
    required this.onNextStep,
  }) : super(key: key);

  @override
  State<Result1Page> createState() => _Result1PageState();
}

class _Result1PageState extends State<Result1Page> {
  Map<String, dynamic>? _jsonConfig;

  static const Map<String, dynamic> _defaultConfig = {
    "shapes": {
      "female": [
        {
          "id": "hourglass",
          "name": "Hourglass",
          "short_name": "Hourglass",
          "description":
              "Chest and hips are balanced, with a clearly defined waist.",
          "why_template":
              "Chest {chest} cm and hips {hips} cm are within {diff_pct}% of each other, while your waist ({waist} cm) is {waist_diff_pct}% narrower. That is the hourglass signature.",
        },
        {
          "id": "rectangle",
          "name": "Rectangle",
          "short_name": "Rectangle",
          "description":
              "Shoulders, waist, and hips have fairly uniform proportions.",
          "why_template":
              "Chest ({chest} cm), waist ({waist} cm), and hips ({hips} cm) follow a balanced vertical line with subtle waist definition.",
        },
        {
          "id": "pear",
          "name": "Pear",
          "short_name": "Pear",
          "description":
              "Hips and thighs are wider than your shoulders and chest.",
          "why_template":
              "Your hips ({hips} cm) are wider than your chest ({chest} cm) with a defined {waist} cm waist, creating a classic pear silhouette.",
        },
        {
          "id": "invertedtri",
          "name": "Inverted Triangle",
          "short_name": "Inverted Tri.",
          "description":
              "Shoulders and chest are broader than your waist and hips.",
          "why_template":
              "Your upper body ({chest} cm chest) is broader than your hips ({hips} cm), giving an athletic inverted triangle proportion.",
        },
        {
          "id": "apple",
          "name": "Apple",
          "short_name": "Apple",
          "description":
              "Fuller midsection with balanced shoulders and slimmer hips.",
          "why_template":
              "Your midsection ({waist} cm waist) carries the fullest proportion relative to your chest ({chest} cm) and hips ({hips} cm).",
        },
      ],
      "male": [
        {
          "id": "rectangle",
          "name": "Rectangle",
          "short_name": "Rectangle",
          "description":
              "Shoulders, chest, and waist are well-aligned in a straight frame.",
          "why_template":
              "Chest ({chest} cm), waist ({waist} cm), and hips ({hips} cm) align evenly for a clean, straight athletic frame.",
        },
        {
          "id": "triangle",
          "name": "Triangle",
          "short_name": "Triangle",
          "description":
              "Lower torso and hips are broader than the shoulders and chest.",
          "why_template":
              "Your hips ({hips} cm) and waist ({waist} cm) carry more width than your chest ({chest} cm).",
        },
        {
          "id": "invertedtri",
          "name": "Inverted Triangle",
          "short_name": "Inverted Tri.",
          "description":
              "Broad shoulders and chest tapering down to a narrower waist.",
          "why_template":
              "Your chest ({chest} cm) tapers sharply toward a {waist} cm waist and {hips} cm hips, creating a V-taper silhouette.",
        },
        {
          "id": "oval",
          "name": "Oval",
          "short_name": "Oval",
          "description":
              "Fuller midsection with softer shoulder and hip lines.",
          "why_template":
              "Your waist ({waist} cm) is the widest point relative to your chest ({chest} cm) and hips ({hips} cm).",
        },
        {
          "id": "trapezoid",
          "name": "Trapezoid",
          "short_name": "Trapezoid",
          "description":
              "Broad upper body tapering naturally to a proportional waist.",
          "why_template":
              "Your chest ({chest} cm) is noticeably broader than your waist ({waist} cm) and hips ({hips} cm) in balanced proportion.",
        },
      ],
    },
    "ratios": {
      "waist_to_hip_label": "Waist-to-hip",
      "waist_to_hip_hint": "Lower = more defined waist",
      "chest_to_hip_label": "Chest-to-hip",
      "chest_to_hip_hint": "Close to 1 = balanced",
    },
  };

  @override
  void initState() {
    super.initState();
    _loadShapeJson();
  }

  Future<void> _loadShapeJson() async {
    try {
      final raw = await rootBundle.loadString('assets/data/body_shapes.json');
      if (mounted) {
        setState(() {
          _jsonConfig = json.decode(raw);
        });
      }
    } catch (e) {
      debugPrint("Error loading body_shapes.json, using fallback: $e");
      if (mounted) {
        setState(() {
          _jsonConfig = _defaultConfig;
        });
      }
    }
  }

  String _normalizeShapeId(String raw) {
    final clean = raw.toLowerCase().trim().replaceAll(' ', '');
    if (clean.contains('inverted')) return 'invertedtri';
    return clean;
  }

  bool _isMale() {
    final g = (widget.scanData['gender'] ?? "").toString().toLowerCase();
    return (g.contains('male') && !g.contains('female')) || g.contains('pria');
  }

  String _getAssetFolder() =>
      _isMale() ? 'assets/body_shape_m' : 'assets/body_shape_w';

  String _resolveGenderAwareShapeId(String rawShape) {
    final clean = rawShape.toLowerCase().trim();

    if (_isMale()) {
      // Output model laki-laki: Oval, Inverted Triangle, Triangle, Rectangle (+ Trapezoid)
      if (clean.contains('inverted')) return 'invertedtri';
      if (clean.contains('trapezoid')) return 'trapezoid';
      if (clean.contains('triangle') || clean.contains('pear')) return 'triangle';
      if (clean.contains('oval') || clean.contains('apple')) return 'oval';
      return 'rectangle';
    } else {
      // Output model perempuan: Hourglass, Bottom Hourglass, Top Hourglass,
      // Triangle (Pear), Inverted Triangle, Rectangle
      if (clean.contains('hourglass')) return 'hourglass';
      if (clean.contains('pear') || (clean.contains('triangle') && !clean.contains('inverted'))) {
        return 'pear';
      }
      if (clean.contains('inverted')) return 'invertedtri';
      if (clean.contains('apple') || clean.contains('oval')) return 'apple';
      if (clean.contains('rectangle')) return 'rectangle';
      return 'hourglass';
    }
  }

  String _getFullBodyImagePath(String shapeId) {
    final prefix = _isMale() ? 'm' : 'w';
    final resolvedId = _resolveGenderAwareShapeId(shapeId);
    return '${_getAssetFolder()}/${prefix}_$resolvedId.png';
  }

  String _getMiniShapeImagePath(String shapeId, bool isHighest) {
    final hex = isHighest ? 'D2A66F' : 'CDBBA5';
    return '${_getAssetFolder()}/${shapeId}_$hex.png';
  }

  num _parseNum(dynamic value, num fallback) {
    if (value == null) return fallback;
    if (value is num) return value;
    return num.tryParse(value.toString()) ?? fallback;
  }

  Map<String, int> _resolveShapeScores(
    List<dynamic> shapeList,
    String topShapeId,
    int topPercent,
  ) {
    final Map<String, int> scores = {};
    dynamic rawScores = widget.scanData['shape_scores'];

    if (rawScores is String && rawScores.isNotEmpty) {
      try {
        rawScores = json.decode(rawScores);
      } catch (_) {}
    }

    if (rawScores is Map && rawScores.isNotEmpty) {
      for (var item in shapeList) {
        final id = item['id'].toString();
        scores[id] = _parseNum(rawScores[id], 0).round();
      }
      return scores;
    }

    final int remaining = (100 - topPercent).clamp(0, 100);
    final int otherCount = shapeList.length - 1;
    int distributed = 0;

    for (int i = 0; i < shapeList.length; i++) {
      final id = shapeList[i]['id'].toString();
      if (id == topShapeId) {
        scores[id] = topPercent;
      } else {
        int share = otherCount > 0 ? (remaining / otherCount).floor() : 0;
        if (i == shapeList.length - 1 && topShapeId != id) {
          share = (remaining - distributed).clamp(0, 100);
        } else {
          distributed += share;
        }
        scores[id] = share;
      }
    }
    return scores;
  }

  String _buildWhyText(String template, num bust, num waist, num hips) {
    final double chestHipDiffPct =
        hips > 0 ? (((bust - hips).abs() / hips) * 100) : 0;
    final double waistSmallerPct =
        hips > 0 ? (((hips - waist) / hips) * 100).clamp(0, 100) : 0;

    return template
        .replaceAll('{chest}', bust.round().toString())
        .replaceAll('{waist}', waist.round().toString())
        .replaceAll('{hips}', hips.round().toString())
        .replaceAll('{diff_pct}', chestHipDiffPct.round().toString())
        .replaceAll('{waist_diff_pct}', waistSmallerPct.round().toString());
  }

  @override
  Widget build(BuildContext context) {
    if (_jsonConfig == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF241B15)),
      );
    }

    final String genderKey = _isMale() ? 'male' : 'female';
    final List<dynamic> shapeList = _jsonConfig!['shapes'][genderKey] ?? [];
    final Map<String, dynamic> ratioTexts = _jsonConfig!['ratios'] ?? {};

    final String detectedShapeId = _resolveGenderAwareShapeId(
      (widget.scanData['body_shape'] ?? "hourglass").toString(),
    );
    final double confRaw =
        _parseNum(widget.scanData['confidence'], 0.80).toDouble();
    final int confPercent = (confRaw * 100).round();

    final num bust = _parseNum(widget.scanData['bust'], 88);
    final num waist = _parseNum(widget.scanData['waist'], 68);
    final num hips = _parseNum(widget.scanData['hips'], 96);

    final double waistToHip = hips > 0 ? waist / hips : 0.71;
    final double chestToHip = hips > 0 ? bust / hips : 0.92;

    final Map<String, int> shapeScores = _resolveShapeScores(
      shapeList,
      detectedShapeId,
      confPercent,
    );

    String highestShapeId = detectedShapeId;
    int maxScore = -1;
    shapeScores.forEach((key, val) {
      if (val > maxScore) {
        maxScore = val;
        highestShapeId = key;
      }
    });

    final int heroIdx = shapeList.indexWhere((s) => s['id'] == detectedShapeId);
    final Map<String, dynamic> heroShapeObj = Map<String, dynamic>.from(
      (heroIdx >= 0 ? shapeList[heroIdx] : shapeList.first) as Map,
    );

    final String whyDescription = _buildWhyText(
      heroShapeObj['why_template'] ?? "",
      bust,
      waist,
      hips,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- 1. HERO CARD (DARK BROWN) ---
          Container(
            width: double.infinity,
            height: 225,
            padding: const EdgeInsets.fromLTRB(22, 22, 12, 0),
            decoration: BoxDecoration(
              color: const Color(0xFF241B15),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 6,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "YOUR BODY SHAPE",
                          style: TextStyle(
                            color: Color(0xFFD6B99B),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          heroShapeObj['name'] ?? "Hourglass",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFF6F1E9),
                            fontSize: 28,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          heroShapeObj['description'] ?? "",
                          style: const TextStyle(
                            color: Color(0xFFD5C9BC),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            SizedBox(
                              width: 48,
                              height: 48,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  CircularProgressIndicator(
                                    value: confRaw,
                                    strokeWidth: 4.5,
                                    backgroundColor:
                                        Colors.white.withOpacity(0.15),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                      Color(0xFFD2A66F),
                                    ),
                                  ),
                                  Center(
                                    child: Text(
                                      "$confPercent%",
                                      style: const TextStyle(
                                        color: Color(0xFFF6F1E9),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                "AI confidence\nfrom 33 body points",
                                style: TextStyle(
                                  color: Color(0xFFD5C9BC),
                                  fontSize: 11,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 4,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: 195,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.05),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(60),
                        ),
                      ),
                      padding: const EdgeInsets.only(top: 12),
                      child: Image.asset(
                        _getFullBodyImagePath(detectedShapeId),
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.accessibility_new_rounded,
                          size: 120,
                          color: Color(0xFFD5C9BC),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // --- 2. COMPARE SHAPES HEADER ---
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Compare shapes",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF241B15),
                ),
              ),
              Text(
                "Match breakdown",
                style: TextStyle(fontSize: 12, color: Color(0xFF8C7D6B)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // --- 3. 5 COLUMNS SHAPE CARDS ---
          Row(
            children: shapeList.map((item) {
              final String id = item['id'].toString();
              final String shortName = item['short_name'] ?? item['name'];
              final int score = shapeScores[id] ?? 0;
              final bool isHighest = id == highestShapeId;
              final bool isDetected = id == detectedShapeId;

              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isDetected
                        ? const Color(0xFF241B15)
                        : const Color(0xFFFCF9F5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDetected
                          ? const Color(0xFF241B15)
                          : const Color(0xFFE5DDD0),
                    ),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 44,
                        child: Image.asset(
                          _getMiniShapeImagePath(id, isHighest),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.person_outline,
                            size: 32,
                            color: isHighest
                                ? const Color(0xFFD2A66F)
                                : const Color(0xFFCDBBA5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        shortName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w600,
                          color: isDetected
                              ? const Color(0xFFD5C9BC)
                              : const Color(0xFF756759),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "$score%",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: isDetected
                              ? const Color(0xFFF6F1E9)
                              : const Color(0xFF241B15),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // --- 4. WHY SHAPE CARD ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE5ECDD),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: Color(0xFF4B6637),
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Why ${heroShapeObj['name']}?",
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF241B15),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        whyDescription,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF3E4A36),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // --- 5. RATIO CARDS ---
          Row(
            children: [
              Expanded(
                child: _buildRatioCard(
                  title: ratioTexts['waist_to_hip_label'] ?? "Waist-to-hip",
                  valueText: waistToHip.toStringAsFixed(2),
                  progress: ((waistToHip - 0.5) / 0.5).clamp(0.05, 0.95),
                  subtitle: ratioTexts['waist_to_hip_hint'] ??
                      "Lower = more defined waist",
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildRatioCard(
                  title: ratioTexts['chest_to_hip_label'] ?? "Chest-to-hip",
                  valueText: chestToHip.toStringAsFixed(2),
                  progress: ((chestToHip - 0.6) / 0.7).clamp(0.05, 0.95),
                  subtitle: ratioTexts['chest_to_hip_hint'] ??
                      "Close to 1 = balanced",
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // --- 6. NEXT BUTTON ---
          SizedBox(
            width: double.infinity,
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
                    "See my measurements",
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFFF6F1E9),
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, color: Color(0xFFF6F1E9)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRatioCard({
    required String title,
    required String valueText,
    required double progress,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFCF9F5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5DDD0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF756759),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                valueText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF241B15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final double dotX = (constraints.maxWidth - 12) * progress;
              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 6,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3D3BA),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Positioned(
                    left: dotX,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: Color(0xFF241B15),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 10.5, color: Color(0xFF8C7D6B)),
          ),
        ],
      ),
    );
  }
}