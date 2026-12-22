import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Result2Page extends StatefulWidget {
  final Map<String, dynamic> scanData;
  final VoidCallback onPreviousStep;
  final VoidCallback onNextStep;

  const Result2Page({
    Key? key,
    required this.scanData,
    required this.onPreviousStep,
    required this.onNextStep,
  }) : super(key: key);

  @override
  State<Result2Page> createState() => _Result2PageState();
}

class _Result2PageState extends State<Result2Page> {
  String _selectedPart = "Chest";
  List _lastThreeScans = [];
  bool _isLoadingHistory = true;

  @override
  void initState() {
    super.initState();
    _fetchLastThreeScans();
  }

  Future<void> _fetchLastThreeScans() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user != null) {
        final response = await supabase
            .from('scan_history')
            .select()
            .eq('user_id', user.id)
            .order('created_at', ascending: false)
            .limit(3);

        final List list = List.from(
          response,
        );

        // Urutkan dari terlama ke terbaru agar scan saat ini ada di paling kanan
        if (mounted) {
          setState(() {
            _lastThreeScans = list.reversed.toList();
          });
        }
      }
    } catch (e) {
      debugPrint("Error fetching last 3 scans: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingHistory = false;
        });
      }
    }
  }

  num _parseNum(dynamic value, num fallback) {
    if (value == null) return fallback;
    if (value is num) return value;
    return num.tryParse(value.toString()) ?? fallback;
  }

  bool _isMale() {
    final g = (widget.scanData['gender'] ?? "").toString().toLowerCase().trim();
    return (g.contains('male') && !g.contains('female')) ||
        g.contains('pria') ||
        g.contains('laki') ||
        g == 'm';
  }

  String _normalizeShapeId(String raw) {
    final clean = raw.toLowerCase().trim().replaceAll(RegExp(r'[\s_-]+'), '');
    if (clean.contains('inverted')) return 'invertedtri';
    if (clean.contains('hourglass')) return 'hourglass';
    if (clean.contains('trapezoid')) return 'trapezoid';
    if (clean.contains('triangle')) return 'triangle';
    if (clean.contains('rect')) return 'rectangle';
    if (clean.contains('pear')) return 'pear';
    if (clean.contains('apple')) return 'apple';
    if (clean.contains('oval')) return 'oval';
    return clean;
  }

  /// Memastikan shapeId selalu cocok dengan daftar file gambar yang ada di folder pria/wanita
  String _resolveGenderAwareShapeId(String rawShape) {
    final clean = _normalizeShapeId(rawShape);
    if (_isMale()) {
      const validMaleShapes = {
        'rectangle',
        'triangle',
        'invertedtri',
        'oval',
        'trapezoid',
      };
      if (validMaleShapes.contains(clean)) return clean;
      if (clean == 'pear') return 'triangle';
      if (clean == 'hourglass') return 'trapezoid';
      if (clean == 'apple') return 'oval';
      return 'rectangle';
    } else {
      const validFemaleShapes = {
        'hourglass',
        'rectangle',
        'pear',
        'invertedtri',
        'apple',
      };
      if (validFemaleShapes.contains(clean)) return clean;
      if (clean == 'triangle') return 'pear';
      if (clean == 'trapezoid') return 'hourglass';
      if (clean == 'oval') return 'apple';
      return 'hourglass';
    }
  }

  /// Mengambil gambar full body awalan w_ atau m_ sesuai gender & body_shape
  String _getFullBodyImagePath() {
    final folder = _isMale() ? 'assets/body_shape_m' : 'assets/body_shape_w';
    final prefix = _isMale() ? 'm' : 'w';
    final rawShape = (widget.scanData['body_shape'] ?? "").toString();
    final shapeId = _resolveGenderAwareShapeId(rawShape);
    return '$folder/${prefix}_$shapeId.png';
  }

  String _formatShortDate(String isoString) {
    try {
      final date = DateTime.parse(isoString).toLocal();
      const months = [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
      ];
      return "${months[date.month - 1]} ${date.day}";
    } catch (e) {
      return "-";
    }
  }

  /// Menentukan ukuran XS-XL berdasarkan nilai cm tiap bagian tubuh
  String _estimatePartSize(String part, num val) {
    final double v = val.toDouble();
    switch (part) {
      case "Chest":
        if (v < 81) return "XS";
        if (v < 86) return "S";
        if (v < 92) return "M";
        if (v < 98) return "L";
        return "XL";
      case "Waist":
        if (v < 63) return "XS";
        if (v < 68) return "S";
        if (v < 74) return "M";
        if (v < 80) return "L";
        return "XL";
      case "Hips":
        if (v < 88) return "XS";
        if (v < 93) return "S";
        if (v < 99) return "M";
        if (v < 105) return "L";
        return "XL";
      case "Shoulder":
      default:
        if (v < 37) return "XS";
        if (v < 39) return "S";
        if (v < 42) return "M";
        if (v < 45) return "L";
        return "XL";
    }
  }

  String _getBoundaryNote(String part, num val) {
    final size = _estimatePartSize(part, val);
    return "Matches size $size chart • ±1.5 cm accuracy";
  }

  @override
  Widget build(BuildContext context) {
    final num chestVal = _parseNum(widget.scanData['bust'], 88);
    final num waistVal = _parseNum(widget.scanData['waist'], 68);
    final num shoulderVal = _parseNum(widget.scanData['shoulder'], 40);
    final num hipsVal = _parseNum(widget.scanData['hips'], 96);

    final Map<String, Map<String, dynamic>> parts = {
      "Shoulder": {
        "dbKey": "shoulder",
        "val": shoulderVal,
        "desc": "Across the upper back from shoulder tip to tip.",
        "anchorY": 0.275,
      },
      "Chest": {
        "dbKey": "bust",
        "val": chestVal,
        "desc": "Around the fullest part of the bust.",
        "anchorY": 0.345,
      },
      "Waist": {
        "dbKey": "waist",
        "val": waistVal,
        "desc": "Around the narrowest part of your natural waist.",
        "anchorY": 0.435,
      },
      "Hips": {
        "dbKey": "hips",
        "val": hipsVal,
        "desc": "Around the fullest part of your hips.",
        "anchorY": 0.525,
      },
    };

    final activePart = parts[_selectedPart] ?? parts["Chest"]!;
    final num activeVal = activePart['val'] as num;
    final String activeSize = _estimatePartSize(_selectedPart, activeVal);
    final String activeDbKey = activePart['dbKey'] as String;

    final List displayScans =
        _lastThreeScans.isNotEmpty ? _lastThreeScans : [widget.scanData];

    final num newestVal = _parseNum(displayScans.last[activeDbKey], activeVal);
    final num oldestVal = _parseNum(displayScans.first[activeDbKey], activeVal);
    final int diff = (newestVal - oldestVal).round();
    final String diffSign = diff >= 0 ? "+$diff" : "$diff";
    final String oldestDate = _formatShortDate(
      (displayScans.first['created_at'] ?? "").toString(),
    );

    double maxScanVal = 1.0;
    for (var s in displayScans) {
      final num v = _parseNum(s[activeDbKey], 0);
      if (v.toDouble() > maxScanVal) maxScanVal = v.toDouble();
    }

    final String fullBodyImagePath = _getFullBodyImagePath();
    final String fallbackImagePath = _isMale()
        ? 'assets/body_shape_m/m_rectangle.png'
        : 'assets/body_shape_w/w_hourglass.png';

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- 1. DARK SILHOUETTE & MEASUREMENT PILLS CARD ---
          Container(
            width: double.infinity,
            height: 330,
            decoration: BoxDecoration(
              color: const Color(0xFF241B15),
              borderRadius: BorderRadius.circular(24),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double boxW = constraints.maxWidth;
                final double boxH = constraints.maxHeight;

                final List<String> partKeys = [
                  "Shoulder",
                  "Chest",
                  "Waist",
                  "Hips"
                ];
                final Map<String, double> pillCenterY = {
                  "Shoulder": boxH * 0.22,
                  "Chest": boxH * 0.41,
                  "Waist": boxH * 0.60,
                  "Hips": boxH * 0.79,
                };

                return Stack(
                  children: [
                    // Badge "cm" di pojok kiri atas
                    Positioned(
                      top: 16,
                      left: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6F1E9),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Text(
                          "cm",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF241B15),
                          ),
                        ),
                      ),
                    ),

                    // Gambar Full Body (w_ atau m_)
                    Positioned(
                      left: 18,
                      top: 26,
                      bottom: 14,
                      width: boxW * 0.42,
                      child: Image.asset(
                        fullBodyImagePath,
                        fit: BoxFit.contain,
                        errorBuilder: (_, error, __) {
                          debugPrint(
                            "Failed loading $fullBodyImagePath: $error",
                          );
                          return Image.asset(
                            fallbackImagePath,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.accessibility_new_rounded,
                              size: 200,
                              color: Color(0xFFCDBBA5),
                            ),
                          );
                        },
                      ),
                    ),

                    // Garis Penghubung CustomPainter
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _MeasurementLinePainter(
                          selectedPart: _selectedPart,
                          bodyCenterX: 18 + (boxW * 0.21),
                          pillLeftX: boxW - 156,
                          parts: parts,
                          pillCenterY: pillCenterY,
                          boxHeight: boxH,
                        ),
                      ),
                    ),

                    // 4 Tombol Pill di Sisi Kanan
                    ...partKeys.map((partName) {
                      final bool isSelected = _selectedPart == partName;
                      final num val = parts[partName]!['val'] as num;
                      final double topPos = pillCenterY[partName]! - 21;

                      return Positioned(
                        right: 16,
                        top: topPos,
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedPart = partName),
                          child: Container(
                            width: 140,
                            height: 42,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFD2A66F)
                                  : const Color(0xFF332820),
                              borderRadius: BorderRadius.circular(21),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFFD2A66F)
                                    : Colors.white.withOpacity(0.12),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  partName,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: isSelected
                                        ? const Color(0xFF241B15)
                                        : const Color(0xFFD5C9BC),
                                  ),
                                ),
                                Text(
                                  val.round().toString(),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: isSelected
                                        ? const Color(0xFF241B15)
                                        : const Color(0xFFF6F1E9),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // --- 2. SELECTED PART DETAIL CARD ---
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
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      _selectedPart,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF241B15),
                      ),
                    ),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: activeVal.round().toString(),
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF8C5828),
                            ),
                          ),
                          const TextSpan(
                            text: " cm",
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF756759),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  activePart['desc'] as String,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF756759),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: ["XS", "S", "M", "L", "XL"].map((size) {
                    final bool isMatch = size == activeSize;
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
                          size,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isMatch
                                ? const Color(0xFFF6F1E9)
                                : const Color(0xFF756759),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Text(
                  _getBoundaryNote(_selectedPart, activeVal),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF8C7D6B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // --- 3. LAST 3 SCANS COMPARISON CARD ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFCF9F5),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE5DDD0)),
            ),
            child: _isLoadingHistory
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: CircularProgressIndicator(
                        color: Color(0xFF241B15),
                        strokeWidth: 2.5,
                      ),
                    ),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Last 3 scans",
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF241B15),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDE6DA),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                displayScans.length > 1
                                    ? "$diffSign cm vs $oldestDate"
                                    : "First scan recorded",
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF8C5828),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        flex: 6,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(displayScans.length, (index) {
                            final scan = displayScans[index];
                            final bool isCurrentScan =
                                index == displayScans.length - 1;
                            final num val =
                                _parseNum(scan[activeDbKey], activeVal);
                            final String dateLabel = _formatShortDate(
                              (scan['created_at'] ?? "").toString(),
                            );

                            final double ratio =
                                (val.toDouble() / maxScanVal).clamp(0.5, 1.0);
                            final double barHeight =
                                26 + (20 * (ratio - 0.5) * 2);

                            return Padding(
                              padding: const EdgeInsets.only(left: 14),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    val.round().toString(),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: isCurrentScan
                                          ? const Color(0xFF241B15)
                                          : const Color(0xFF756759),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    width: 24,
                                    height: barHeight,
                                    decoration: BoxDecoration(
                                      color: isCurrentScan
                                          ? const Color(0xFF241B15)
                                          : const Color(0xFFD6C2A8),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    dateLabel,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: isCurrentScan
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isCurrentScan
                                          ? const Color(0xFF241B15)
                                          : const Color(0xFF8C7D6B),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 20),

          // --- 4. BOTTOM NAVIGATION (BACK + FIND MY SIZE) ---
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
                          "Find my size",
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
}

/// Painter untuk menggambar garis ukur di tubuh & garis lengkung ke tombol pill
class _MeasurementLinePainter extends CustomPainter {
  final String selectedPart;
  final double bodyCenterX;
  final double pillLeftX;
  final Map<String, Map<String, dynamic>> parts;
  final Map<String, double> pillCenterY;
  final double boxHeight;

  _MeasurementLinePainter({
    required this.selectedPart,
    required this.bodyCenterX,
    required this.pillLeftX,
    required this.parts,
    required this.pillCenterY,
    required this.boxHeight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Map<String, double> halfSpanMap = {
      "Shoulder": 28,
      "Chest": 23,
      "Waist": 17,
      "Hips": 25,
    };

    parts.forEach((partName, info) {
      final bool isSelected = partName == selectedPart;
      final double anchorY = boxHeight * (info['anchorY'] as double);
      final double halfSpan = halfSpanMap[partName] ?? 22;

      final Offset leftDot = Offset(bodyCenterX - halfSpan, anchorY);
      final Offset rightDot = Offset(bodyCenterX + halfSpan, anchorY);
      final Offset targetPill = Offset(pillLeftX, pillCenterY[partName]!);

      final Paint linePaint = Paint()
        ..color = isSelected
            ? const Color(0xFFD2A66F)
            : Colors.white.withOpacity(0.28)
        ..strokeWidth = isSelected ? 2.0 : 1.2
        ..style = PaintingStyle.stroke;

      // 1. Garis horizontal melintasi tubuh
      canvas.drawLine(leftDot, rightDot, linePaint);

      // 2. Garis kurva dari titik kanan tubuh menuju pill button
      final Path curve = Path()
        ..moveTo(rightDot.dx, rightDot.dy)
        ..cubicTo(
          rightDot.dx + 35,
          rightDot.dy,
          targetPill.dx - 35,
          targetPill.dy,
          targetPill.dx,
          targetPill.dy,
        );
      canvas.drawPath(curve, linePaint);

      // 3. Titik lingkaran kecil pada kedua ujung garis di tubuh
      final Paint dotFill = Paint()
        ..color = isSelected ? const Color(0xFF241B15) : const Color(0xFF332820)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(leftDot, 3.5, dotFill);
      canvas.drawCircle(leftDot, 3.5, linePaint);
      canvas.drawCircle(rightDot, 3.5, dotFill);
      canvas.drawCircle(rightDot, 3.5, linePaint);
    });
  }

  @override
  bool shouldRepaint(covariant _MeasurementLinePainter oldDelegate) {
    return oldDelegate.selectedPart != selectedPart;
  }
}