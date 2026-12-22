import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'main_navigation.dart';

class LoadDataPage extends StatefulWidget {
  final String gender;
  final double height;
  final double? weight;
  final String? imagePath;

  const LoadDataPage({
    Key? key,
    required this.gender,
    required this.height,
    this.weight,
    this.imagePath,
  }) : super(key: key);

  @override
  State<LoadDataPage> createState() => _LoadDataPageState();
}

class _LoadDataPageState extends State<LoadDataPage> {
  int _progress = 0;
  bool _isCalculated = false;
  bool _isProcessingDone = false;
  bool _hasError = false;

  int _bust = 0;
  int _waist = 0;
  int _hips = 0;
  String _bodyShape = "";

  Size? _imagePixelSize;
  Pose? _detectedPose;

  @override
  void initState() {
    super.initState();
    _initPhotoAndPose();
    _runScanPipeline();
  }

  /// Membaca dimensi piksel foto & mendeteksi 33 titik pose secara lokal
  Future<void> _initPhotoAndPose() async {
    if (widget.imagePath == null) return;
    final file = File(widget.imagePath!);
    if (!await file.exists()) return;

    try {
      final bytes = await file.readAsBytes();
      final decodedImage = await decodeImageFromList(bytes);
      if (mounted && decodedImage.height > 0) {
        setState(() {
          _imagePixelSize = Size(
            decodedImage.width.toDouble(),
            decodedImage.height.toDouble(),
          );
        });
      }
    } catch (e) {
      debugPrint("Image decode error: $e");
    }

    final detector = PoseDetector(
      options: PoseDetectorOptions(mode: PoseDetectionMode.single),
    );
    try {
      final inputImage = InputImage.fromFilePath(widget.imagePath!);
      final poses = await detector.processImage(inputImage);
      if (mounted && poses.isNotEmpty) {
        setState(() => _detectedPose = poses.first);
      }
    } catch (e) {
      debugPrint("Pose detection error: $e");
    } finally {
      await detector.close();
    }
  }

  Future<void> _runScanPipeline() async {
    bool apiDone = false;
    final apiTask =
        _callApiAndInsertSupabase().whenComplete(() => apiDone = true);

    while (!apiDone && _progress < 72) {
      await Future.delayed(const Duration(milliseconds: 70));
      if (mounted) setState(() => _progress++);
    }

    await apiTask;
    if (_hasError) return;

    while (_progress < 100) {
      await Future.delayed(const Duration(milliseconds: 25));
      if (mounted) setState(() => _progress++);
    }

    if (mounted) setState(() => _isProcessingDone = true);
  }

  Future<void> _callApiAndInsertSupabase() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception("User belum login.");
      if (widget.imagePath == null) throw Exception("Foto tidak ditemukan.");

      var apiUrl = dotenv.env['SIZEMOO_API_URL']?.trim() ?? "";
      if (apiUrl.isEmpty) throw Exception("SIZEMOO_API_URL kosong di .env");
      if (apiUrl.endsWith('/')) apiUrl = apiUrl.substring(0, apiUrl.length - 1);
      if (!apiUrl.endsWith('/scan')) apiUrl = '$apiUrl/scan';

      final g = widget.gender.toLowerCase();
      final genderNorm =
          (g.contains('male') && !g.contains('female')) || g == 'pria'
              ? 'male'
              : 'female';

      // 1. Kirim foto ke API (POST /scan)
      final req = http.MultipartRequest('POST', Uri.parse(apiUrl))
        ..fields['height'] = widget.height.toString()
        ..fields['gender'] = genderNorm
        ..fields['mode'] = '1'
        ..files.add(
          await http.MultipartFile.fromPath('front', widget.imagePath!),
        );

      if (widget.weight != null) {
        req.fields['weight'] = widget.weight.toString();
      }

      final res = await req.send().timeout(const Duration(seconds: 60));
      final body = await res.stream.bytesToString();
      if (res.statusCode != 200) {
        throw Exception("API Error (${res.statusCode}): $body");
      }

      final decoded = json.decode(body);
      final Map<String, dynamic> scan =
          Map<String, dynamic>.from(decoded['scan'] ?? decoded);

      // 2. Format shape_scores untuk UI
      Map<String, int>? mappedScores;
      if (scan['shape_scores'] is Map) {
        final raw =
            (scan['shape_scores']['scores'] ?? scan['shape_scores']) as Map;
        int pct(List<String> keys) {
          for (final k in keys) {
            if (raw[k] is num) {
              final v = (raw[k] as num).toDouble();
              return (v <= 1.0 ? v * 100 : v).round();
            }
          }
          return 0;
        }

        mappedScores = {
          'hourglass': pct(['Hourglass', 'hourglass']),
          'rectangle': pct(['Rectangle', 'rectangle']),
          'pear': pct(['Triangle (Pear)', 'Pear', 'pear', 'Triangle']),
          'triangle': pct(['Triangle', 'triangle']),
          'invertedtri': pct(['Inverted Triangle', 'invertedtri']),
          'apple': pct(['Oval', 'Apple', 'apple']),
          'oval': pct(['Oval', 'oval']),
          'trapezoid': pct(['Trapezoid', 'trapezoid']),
        };
      }

      // 3. Simpan ke tabel public.scan_history Supabase
      await supabase.from('scan_history').insert({
        'user_id': user.id,
        'gender': genderNorm,
        'height': widget.height,
        if (widget.weight != null) 'weight': widget.weight,
        'bust': scan['bust'],
        'waist': scan['waist'],
        'hips': scan['hips'],
        'shoulder': scan['shoulder'],
        'body_shape': scan['body_shape'],
        'confidence': scan['confidence'],
        'recommended_size': scan['recommended_size'],
        'top_size': scan['top_size'],
        'bottom_size': scan['bottom_size'],
        'size_warning': scan['size_warning'],
        'body_ratio': scan['body_ratio'],
        'shape_scores': mappedScores,
      });

      if (mounted) {
        setState(() {
          _bust = ((scan['bust'] ?? 0) as num).round();
          _waist = ((scan['waist'] ?? 0) as num).round();
          _hips = ((scan['hips'] ?? 0) as num).round();
          _bodyShape = (scan['body_shape'] ?? "").toString();
          _isCalculated = true;
        });
      }
    } catch (e) {
      debugPrint("Scan error: $e");
      if (mounted) {
        setState(() => _hasError = true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Analisis gagal: $e"),
            backgroundColor: Colors.red.shade800,
          ),
        );
      }
    }
  }

  /// Menghitung posisi Y pill label agar sejajar dengan bahu & pinggul
  Map<String, double> _getPillYPositions(double boxWidth, double boxHeight) {
    if (_detectedPose != null && _imagePixelSize != null) {
      final lSh = _detectedPose!.landmarks[PoseLandmarkType.leftShoulder];
      final rSh = _detectedPose!.landmarks[PoseLandmarkType.rightShoulder];
      final lHip = _detectedPose!.landmarks[PoseLandmarkType.leftHip];
      final rHip = _detectedPose!.landmarks[PoseLandmarkType.rightHip];

      if (lSh != null && rSh != null && lHip != null && rHip != null) {
        final fitted = _computeContainRect(
          _imagePixelSize!,
          Size(boxWidth, boxHeight),
        );
        final scaleY = fitted.height / _imagePixelSize!.height;
        final shY = fitted.top + (((lSh.y + rSh.y) / 2) * scaleY);
        final hipY = fitted.top + (((lHip.y + rHip.y) / 2) * scaleY);
        final torso = (hipY - shY).clamp(24.0, boxHeight * 0.55);

        return {
          'chest': shY + torso * 0.25,
          'waist': shY + torso * 0.65,
          'hips': hipY + torso * 0.08,
        };
      }
    }
    return {
      'chest': boxHeight * 0.28,
      'waist': boxHeight * 0.44,
      'hips': boxHeight * 0.60,
    };
  }

  /// Menghitung area gambar dengan BoxFit.contain (tinggi penuh container, lebar mengikuti rasio foto)
  static Rect _computeContainRect(Size imageSize, Size containerSize) {
    final double imgRatio = imageSize.width / imageSize.height;
    final double boxRatio = containerSize.width / containerSize.height;

    double drawW, drawH;
    if (imgRatio > boxRatio) {
      drawW = containerSize.width;
      drawH = containerSize.width / imgRatio;
    } else {
      drawH = containerSize.height;
      drawW = containerSize.height * imgRatio;
    }

    final double offsetX = (containerSize.width - drawW) / 2;
    final double offsetY = (containerSize.height - drawH) / 2;
    return Rect.fromLTWH(offsetX, offsetY, drawW, drawH);
  }

  @override
  Widget build(BuildContext context) {
    // Tinggi foto dibuat konsisten & lebih ringkas (290 px), lebar foto otomatis menyesuaikan di tengah
    const double previewHeight = 290.0;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F1E9),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- 1. HEADER & PERSENTASE ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isProcessingDone
                              ? "Analysis complete"
                              : (_hasError
                                  ? "Analysis failed"
                                  : "Analyzing body..."),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF2B1E16),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _isProcessingDone
                              ? "Your results are ready to reveal."
                              : "Reading 33 body landmarks.",
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF756759),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    "$_progress%",
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF8C5828),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // --- 2. FOTO PREVIEW (TINGGI TETAP 290PX, LEBAR FOTO MENGIKUTI TINGGI DI TENGAH) ---
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: double.infinity,
                  height: previewHeight,
                  color: const Color(0xFF1C140F),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final w = box.maxWidth;
                      final h = box.maxHeight;
                      final yPos = _getPillYPositions(w, h);

                      // Menentukan posisi Y pill yang tidak saling bertumpuk pada tinggi 290px
                      final double chestPillTop =
                          (yPos['chest']! - 12).clamp(44.0, h - 132);
                      final double waistPillTop = (yPos['waist']! - 12)
                          .clamp(chestPillTop + 32, h - 98);
                      final double hipsPillTop = (yPos['hips']! - 12)
                          .clamp(waistPillTop + 32, h - 64);

                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          // Foto berpusat di tengah (lebar mengikuti tinggi, sisa ruang kiri-kanan)
                          if (widget.imagePath != null &&
                              File(widget.imagePath!).existsSync())
                            Center(
                              child: Opacity(
                                opacity: 0.72,
                                child: Image.file(
                                  File(widget.imagePath!),
                                  height: previewHeight,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            )
                          else
                            Center(
                              child: Icon(
                                Icons.accessibility_new_rounded,
                                size: 170,
                                color: const Color(0xFF4A3B31).withOpacity(0.6),
                              ),
                            ),

                          // Overlay 33 Titik Sendi & Garis Ukur
                          CustomPaint(
                            painter: _MediaPipePosePainter(
                              pose: _detectedPose,
                              imageSize: _imagePixelSize,
                              showLines: _isCalculated,
                              yPositions: yPos,
                            ),
                          ),

                          // Badge Status di Kiri Atas
                          Positioned(
                            top: 14,
                            left: 14,
                            child: _badge(
                              _isProcessingDone ? "Complete" : "Scanning",
                              _isProcessingDone
                                  ? const Color(0xFFD69849)
                                  : const Color(0xFF6BBF73),
                            ),
                          ),

                          // Pill Hasil Pengukuran di Sisi Kanan
                          if (_isCalculated) ...[
                            Positioned(
                              top: chestPillTop,
                              right: 14,
                              child: _pill("Chest $_bust"),
                            ),
                            Positioned(
                              top: waistPillTop,
                              right: 14,
                              child: _pill("Waist $_waist"),
                            ),
                            Positioned(
                              top: hipsPillTop,
                              right: 14,
                              child: _pill("Hips $_hips"),
                            ),
                            Positioned(
                              bottom: 14,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF6F1E9),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text.rich(
                                    TextSpan(
                                      style: const TextStyle(fontSize: 12.5),
                                      children: [
                                        const TextSpan(
                                          text: "Detected  ",
                                          style: TextStyle(
                                            color: Color(0xFF756759),
                                          ),
                                        ),
                                        TextSpan(
                                          text: _bodyShape,
                                          style: const TextStyle(
                                            color: Color(0xFF2B1E16),
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // --- 3. PROGRESS BAR & 5 STEPS ---
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _progress / 100,
                  minHeight: 6,
                  backgroundColor: const Color(0xFFDDD1BE),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF2B1E16)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _step("Photo", _progress >= 25),
                  _step("33 points", _progress >= 50),
                  _step("To cm", _progress >= 72),
                  _step("Shape", _progress >= 90),
                  _step("Size", _progress >= 100),
                ],
              ),
              const SizedBox(height: 20),

              // --- 4. DID YOU KNOW CARD ---
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE6DA),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFCF9F5),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.history_edu_rounded,
                        color: Color(0xFF8C5828),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "DID YOU KNOW?",
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF8C5828),
                              letterSpacing: 0.6,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            "Your result is saved to History so you can track changes over time.",
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF5C4632),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- 5. BUTTON ---
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isProcessingDone
                      ? () => Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const MainNavigation(initialIndex: 1),
                            ),
                            (_) => false,
                          )
                      : (_hasError
                          ? () {
                              setState(() {
                                _hasError = false;
                                _progress = 0;
                              });
                              _runScanPipeline();
                            }
                          : null),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2B1E16),
                    disabledBackgroundColor: const Color(0xFFDDD1BE),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    _isProcessingDone
                        ? "Reveal my results →"
                        : (_hasError ? "Retry Analysis" : "Processing..."),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: (_isProcessingDone || _hasError)
                          ? const Color(0xFFF6F1E9)
                          : const Color(0xFF756759),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String text, Color dot) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.45),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
            Text(
              text,
              style: const TextStyle(
                color: Color(0xFFF6F1E9),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      );

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF6F1E9),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF2B1E16),
          ),
        ),
      );

  Widget _step(String label, bool done) => Column(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: done ? const Color(0xFF2B1E16) : const Color(0xFFDDD1BE),
              shape: BoxShape.circle,
            ),
            child: Icon(
              done ? Icons.check_rounded : Icons.circle,
              color: done ? const Color(0xFFF6F1E9) : const Color(0xFFA39585),
              size: done ? 16 : 8,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: done ? FontWeight.bold : FontWeight.w500,
              color: done ? const Color(0xFF2B1E16) : const Color(0xFF756759),
            ),
          ),
        ],
      );
}

/// Painter otomatis dari titik sendi asli MediaPipe Pose (google_mlkit_pose_detection)
class _MediaPipePosePainter extends CustomPainter {
  final Pose? pose;
  final Size? imageSize;
  final bool showLines;
  final Map<String, double> yPositions;

  _MediaPipePosePainter({
    required this.pose,
    required this.imageSize,
    required this.showLines,
    required this.yPositions,
  });

  @override
  void paint(Canvas canvas, Size s) {
    const gold = Color(0xFFD69849);
    const cream = Color(0xFFF6F1E9);

    // 1. Gambar 4 siku sudut emas
    final corner = Paint()
      ..color = gold
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const p = 14.0, l = 20.0;
    canvas.drawPath(
      Path()
        ..moveTo(p, p + l)
        ..lineTo(p, p)
        ..lineTo(p + l, p),
      corner,
    );
    canvas.drawPath(
      Path()
        ..moveTo(s.width - p - l, p)
        ..lineTo(s.width - p, p)
        ..lineTo(s.width - p, p + l),
      corner,
    );
    canvas.drawPath(
      Path()
        ..moveTo(p, s.height - p - l)
        ..lineTo(p, s.height - p)
        ..lineTo(p + l, s.height - p),
      corner,
    );
    canvas.drawPath(
      Path()
        ..moveTo(s.width - p - l, s.height - p)
        ..lineTo(s.width - p, s.height - p)
        ..lineTo(s.width - p, s.height - p - l),
      corner,
    );

    if (pose == null || imageSize == null) return;

    // Sesuaikan koordinat landmark dengan area foto di tengah (tinggi 290px, lebar proporsional)
    final fitted = _LoadDataPageState._computeContainRect(imageSize!, s);
    final sx = fitted.width / imageSize!.width;
    final sy = fitted.height / imageSize!.height;

    Offset? pt(PoseLandmarkType type) {
      final lm = pose!.landmarks[type];
      if (lm == null || lm.likelihood < 0.5) return null;
      return Offset(fitted.left + (lm.x * sx), fitted.top + (lm.y * sy));
    }

    // 2. Gambar tulang & titik sendi asli MediaPipe
    final line = Paint()
      ..color = gold.withOpacity(0.85)
      ..strokeWidth = 2.0;
    final dot = Paint()..color = gold;

    const connections = [
      [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
      [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
      [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
      [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
      [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
      [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
      [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
      [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
      [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
      [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
      [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
      [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
    ];

    for (final pair in connections) {
      final a = pt(pair[0]), b = pt(pair[1]);
      if (a != null && b != null) canvas.drawLine(a, b, line);
    }

    for (final lm in pose!.landmarks.values) {
      if (lm.likelihood >= 0.5) {
        canvas.drawCircle(
          Offset(fitted.left + (lm.x * sx), fitted.top + (lm.y * sy)),
          3.0,
          dot,
        );
      }
    }

    // 3. Gambar garis ukur Chest, Waist, Hips mengikuti lebar bahu & pinggul asli
    final lSh = pt(PoseLandmarkType.leftShoulder);
    final rSh = pt(PoseLandmarkType.rightShoulder);
    final lHip = pt(PoseLandmarkType.leftHip);
    final rHip = pt(PoseLandmarkType.rightHip);

    if (showLines &&
        lSh != null &&
        rSh != null &&
        lHip != null &&
        rHip != null) {
      final dash = Paint()
        ..color = cream
        ..strokeWidth = 1.8;
      final ptr = Paint()
        ..color = cream.withOpacity(0.85)
        ..strokeWidth = 1.2;
      final dotCream = Paint()..color = cream;
      final rightX = s.width - 96;

      final minShX = lSh.dx < rSh.dx ? lSh.dx : rSh.dx;
      final maxShX = lSh.dx > rSh.dx ? lSh.dx : rSh.dx;
      final minHipX = lHip.dx < rHip.dx ? lHip.dx : rHip.dx;
      final maxHipX = lHip.dx > rHip.dx ? lHip.dx : rHip.dx;
      final midX = (minShX + maxShX) / 2;
      final waistHalf = ((maxHipX - minHipX) / 2) * 0.78;

      final linesData = [
        [yPositions['chest']!, minShX, maxShX],
        [yPositions['waist']!, midX - waistHalf, midX + waistHalf],
        [yPositions['hips']!, minHipX - 5, maxHipX + 5],
      ];

      for (final item in linesData) {
        final y = item[0], x1 = item[1], x2 = item[2];
        for (double x = x1; x < x2; x += 8) {
          canvas.drawLine(
            Offset(x, y),
            Offset((x + 4).clamp(x1, x2), y),
            dash,
          );
        }
        canvas.drawCircle(Offset(x1, y), 2.5, dotCream);
        canvas.drawCircle(Offset(x2, y), 2.5, dotCream);
        canvas.drawLine(Offset(x2, y), Offset(rightX, y), ptr);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MediaPipePosePainter old) =>
      old.pose != pose ||
      old.showLines != showLines ||
      old.imageSize != imageSize;
}