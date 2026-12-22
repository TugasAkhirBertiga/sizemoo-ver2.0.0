import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

class HistoryDetailPage extends StatefulWidget {
  final Map<String, dynamic> scanData;

  const HistoryDetailPage({Key? key, required this.scanData}) : super(key: key);

  @override
  State<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<HistoryDetailPage> {
  String _shapeSummaryDesc = "";
  List<String> _wearMoreTips = [];
  List<String> _skipTips = [];

  @override
  void initState() {
    super.initState();
    _loadJsonMetadata();
  }

  bool _isMale() {
    final g = (widget.scanData['gender'] ?? "").toString().toLowerCase();
    return (g.contains('male') && !g.contains('female')) || g.contains('pria');
  }

  String _normalizeShapeId(String raw) {
    final clean = raw.toLowerCase().trim().replaceAll(' ', '');
    if (clean.contains('inverted')) return 'invertedtri';
    return clean;
  }

  String _normalizeShapeName(String raw) {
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

  String _getFullBodyImagePath() {
    final folder = _isMale() ? 'assets/body_shape_m' : 'assets/body_shape_w';
    final prefix = _isMale() ? 'm' : 'w';
    final shapeId = _normalizeShapeId(
      widget.scanData['body_shape'] ?? "hourglass",
    );
    return '$folder/${prefix}_$shapeId.png';
  }

  Future<void> _loadJsonMetadata() async {
    final String genderKey = _isMale() ? 'male' : 'female';
    final String shapeId = _normalizeShapeId(
      widget.scanData['body_shape'] ?? "hourglass",
    );
    final String shapeName = _normalizeShapeName(
      widget.scanData['body_shape'] ?? "Hourglass",
    );

    // 1. Ambil deskripsi bentuk tubuh dari body_shapes.json
    try {
      final rawShapes = await rootBundle.loadString(
        'assets/data/body_shapes.json',
      );
      final Map<String, dynamic> decodedShapes = json.decode(rawShapes);
      final List<dynamic> list = decodedShapes['shapes'][genderKey] ?? [];
      final found = list.firstWhere(
        (item) => item['id'].toString() == shapeId,
        orElse: () => null,
      );
      if (mounted && found != null) {
        setState(() {
          _shapeSummaryDesc = found['description']?.toString() ?? "";
        });
      }
    } catch (e) {
      debugPrint("Error loading body_shapes.json: $e");
    }

    // 2. Ambil Do & Don't dari guidelines.json
    try {
      final rawGuidelines = await rootBundle.loadString(
        'assets/data/guidelines.json',
      );
      final List<dynamic> guideList = json.decode(rawGuidelines);
      final matched = guideList.firstWhere(
        (item) =>
            item['gender'].toString().toLowerCase() == genderKey &&
            item['body_shape'].toString().toLowerCase() ==
                shapeName.toLowerCase(),
        orElse: () => null,
      );
      if (mounted && matched != null) {
        setState(() {
          _wearMoreTips = List<String>.from(matched['dos'] ?? []);
          _skipTips = List<String>.from(matched['donts'] ?? []);
        });
      }
    } catch (e) {
      debugPrint("Error loading guidelines.json: $e");
    }
  }

  String _formatDate(String? isoString) {
    if (isoString == null || isoString.isEmpty) return "-";
    try {
      final date = DateTime.parse(isoString).toLocal();
      const months = [
        "Jan",
        "Feb",
        "Mar",
        "Apr",
        "May",
        "Jun",
        "Jul",
        "Aug",
        "Sep",
        "Oct",
        "Nov",
        "Dec",
      ];
      return "${months[date.month - 1]} ${date.day}, ${date.year}";
    } catch (e) {
      return "-";
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.scanData;
    final String dateStr = _formatDate(data['created_at']?.toString());
    final String genderDisplay = _isMale() ? "Male" : "Female";
    final String heightStr = (data['height'] is num)
        ? (data['height'] as num).round().toString()
        : (data['height']?.toString() ?? "-");

    final String bodyShape = _normalizeShapeName(
      data['body_shape']?.toString() ?? "Hourglass",
    );
    final double confRaw = (data['confidence'] ?? 0.0) is num
        ? (data['confidence'] as num).toDouble()
        : 0.0;
    final int confPercent = (confRaw * 100).round();

    final num chest = data['bust'] ?? 0;
    final num waist = data['waist'] ?? 0;
    final num hips = data['hips'] ?? 0;
    final num shoulder = data['shoulder'] ?? 0;

    final String waistToHip = hips > 0
        ? (waist / hips).toStringAsFixed(2)
        : "-";
    final String chestToHip = hips > 0
        ? (chest / hips).toStringAsFixed(2)
        : "-";

    final String topSize = (data['top_size'] ?? data['recommended_size'] ?? "M")
        .toString()
        .toUpperCase();
    final String? sizeWarning = data['size_warning']?.toString();

    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- 1. HEADER DENGAN TOMBOL BACK ---
              Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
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
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Scan Summary",
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF241B15),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "$dateStr • $genderDisplay • $heightStr cm",
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF756759),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // --- 2. SECTION 1: BODY SHAPE SUMMARY ---
              Container(
                width: double.infinity,
                height: 195,
                padding: const EdgeInsets.fromLTRB(20, 20, 12, 0),
                decoration: BoxDecoration(
                  color: const Color(0xFF241B15),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "BODY SHAPE",
                              style: TextStyle(
                                color: Color(0xFFD6B99B),
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              bodyShape,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFF6F1E9),
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _shapeSummaryDesc.isNotEmpty
                                  ? _shapeSummaryDesc
                                  : "Detected from 33 body landmarks.",
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFFD5C9BC),
                                fontSize: 11.5,
                                height: 1.35,
                              ),
                            ),
                            const Spacer(),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    "$confPercent% AI Confidence",
                                    style: const TextStyle(
                                      color: Color(0xFFD2A66F),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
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
                          height: 170,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(50),
                            ),
                          ),
                          padding: const EdgeInsets.only(top: 10),
                          child: Image.asset(
                            _getFullBodyImagePath(),
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.accessibility_new_rounded,
                              size: 100,
                              color: Color(0xFFD5C9BC),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Ratio Mini Row
              Row(
                children: [
                  Expanded(
                    child: _buildCompactStatCard(
                      label: "Waist-to-hip",
                      value: waistToHip,
                      hint: "Lower = defined waist",
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildCompactStatCard(
                      label: "Chest-to-hip",
                      value: chestToHip,
                      hint: "Close to 1 = balanced",
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // --- 3. SECTION 2: BODY MEASUREMENTS ---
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
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Body Measurements",
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF241B15),
                          ),
                        ),
                        Text(
                          "in cm",
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF8C7D6B),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(child: _buildMeasurementPill("Chest", chest)),
                        const SizedBox(width: 10),
                        Expanded(child: _buildMeasurementPill("Waist", waist)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _buildMeasurementPill("Hips", hips)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _buildMeasurementPill("Shoulder", shoulder),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // --- 4. SECTION 3: RECOMMENDED TOPS SIZE ---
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
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "RECOMMENDED • TOPS",
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF8C5828),
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Uniqlo ${_isMale() ? "Men's" : "Women's"} Size Chart",
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF241B15),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Matched to Chest ${chest.round()} cm & Waist ${waist.round()} cm",
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF756759),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF241B15),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            topSize,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFF6F1E9),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: ["XS", "S", "M", "L", "XL"].map((sz) {
                        final bool isMatch = sz == topSize;
                        return Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isMatch
                                  ? const Color(0xFF241B15)
                                  : const Color(0xFFEDE6DA),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              sz,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: isMatch
                                    ? const Color(0xFFF6F1E9)
                                    : const Color(0xFF756759),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    if (sizeWarning != null && sizeWarning.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4EAD8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 16,
                              color: Color(0xFF8C5828),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                sizeWarning,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF5C4632),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // --- 5. SECTION 4: STYLE GUIDELINES SUMMARY ---
              if (_wearMoreTips.isNotEmpty || _skipTips.isNotEmpty)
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
                      Text(
                        "Style Tips for $bodyShape",
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF241B15),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ..._wearMoreTips.map(
                        (tip) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.check_circle_rounded,
                                size: 17,
                                color: Color(0xFF4B6637),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  tip,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF241B15),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_skipTips.isNotEmpty) ...[
                        const Divider(color: Color(0xFFE5DDD0), height: 20),
                        ..._skipTips.map(
                          (tip) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.cancel_rounded,
                                  size: 17,
                                  color: Color(0xFF9E4736),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    tip,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF756759),
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompactStatCard({
    required String label,
    required String value,
    required String hint,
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
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF756759),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF241B15),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: const TextStyle(fontSize: 10.5, color: Color(0xFF8C7D6B)),
          ),
        ],
      ),
    );
  }

  Widget _buildMeasurementPill(String label, num value) {
    final String valText = value > 0 ? "${value.round()} cm" : "-";
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFEDE6DA),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF756759),
            ),
          ),
          Text(
            valText,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: Color(0xFF241B15),
            ),
          ),
        ],
      ),
    );
  }
}
