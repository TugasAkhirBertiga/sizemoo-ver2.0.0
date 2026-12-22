import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:image_picker/image_picker.dart';

import 'load_data_page.dart';

class CameraPage extends StatefulWidget {
  final String gender;
  final double height;
  final double? weight;
  final String? initialImagePath;

  const CameraPage({
    Key? key,
    required this.gender,
    required this.height,
    this.weight,
    this.initialImagePath,
  }) : super(key: key);

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  int _selectedCameraIndex = 0;
  bool _isCameraInitialized = false;
  bool _isLoading = false;

  String? _activeImagePath;
  final ImagePicker _picker = ImagePicker();

  // --- REAL-TIME POSE & LIGHTING DETECTOR ---
  late final PoseDetector _poseDetector;
  bool _isProcessingFrame = false;
  DateTime _lastProcessedTime = DateTime.fromMillisecondsSinceEpoch(0);

  // Status Guide Real-time (Hijau jika true, Merah jika false)
  bool _isFullBodyVisible = false;
  bool _isDistanceOk = false;
  bool _isLightingOk = false;
  bool _isPoseOk = false;
  double _estimatedDistanceMeters = 1.5;

  @override
  void initState() {
    super.initState();
    _poseDetector = PoseDetector(
      options: PoseDetectorOptions(
        mode: PoseDetectionMode.stream,
        model: PoseDetectionModel.base,
      ),
    );

    _activeImagePath = widget.initialImagePath;
    if (_activeImagePath == null) {
      _initCamera();
    } else {
      _analyzeStaticImage(_activeImagePath!);
    }
  }

  Future<void> _initCamera([int cameraIndex = 0]) async {
    try {
      _cameras ??= await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        if (_controller != null) {
          if (_controller!.value.isStreamingImages) {
            await _controller!.stopImageStream();
          }
          await _controller!.dispose();
        }

        _selectedCameraIndex = cameraIndex % _cameras!.length;
        _controller = CameraController(
          _cameras![_selectedCameraIndex],
          ResolutionPreset.medium, // Medium agar stream ML Kit ringan & mulus
          enableAudio: false,
          imageFormatGroup: Platform.isAndroid
              ? ImageFormatGroup.nv21
              : ImageFormatGroup.bgra8888,
        );

        await _controller!.initialize();
        if (!mounted) return;

        setState(() {
          _isCameraInitialized = true;
        });

        await _controller!.startImageStream(_processCameraImage);
      }
    } catch (e) {
      debugPrint("Camera initialization error: $e");
    }
  }

  /// Analisis real-time setiap frame kamera (throttled ~180ms agar tidak lag)
  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessingFrame || _activeImagePath != null || _isLoading) return;

    final now = DateTime.now();
    if (now.difference(_lastProcessedTime).inMilliseconds < 180) return;

    _isProcessingFrame = true;
    _lastProcessedTime = now;

    try {
      final bool lightingGood = _checkLightingFromFrame(image);
      final inputImage = _convertCameraImage(image);
      if (inputImage == null) {
        _isProcessingFrame = false;
        return;
      }

      final poses = await _poseDetector.processImage(inputImage);

      final rotation = inputImage.metadata?.rotation;
      final bool isRotated =
          rotation == InputImageRotation.rotation90deg ||
          rotation == InputImageRotation.rotation270deg;
      final double frameW = isRotated
          ? image.height.toDouble()
          : image.width.toDouble();
      final double frameH = isRotated
          ? image.width.toDouble()
          : image.height.toDouble();

      if (poses.isEmpty) {
        if (mounted) {
          setState(() {
            _isLightingOk = lightingGood;
            _isFullBodyVisible = false;
            _isDistanceOk = false;
            _isPoseOk = false;
          });
        }
      } else {
        _evaluatePose(poses.first, frameW, frameH, lightingGood);
      }
    } catch (e) {
      debugPrint("Stream pose error: $e");
    } finally {
      _isProcessingFrame = false;
    }
  }

  /// Analisis jika user memilih foto dari galeri
  Future<void> _analyzeStaticImage(String path) async {
    try {
      final file = File(path);
      final bytes = await file.readAsBytes();
      final decoded = await decodeImageFromList(bytes);

      final inputImage = InputImage.fromFilePath(path);
      final poses = await _poseDetector.processImage(inputImage);

      if (poses.isNotEmpty) {
        _evaluatePose(
          poses.first,
          decoded.width.toDouble(),
          decoded.height.toDouble(),
          true,
        );
      } else if (mounted) {
        setState(() {
          _isFullBodyVisible = false;
          _isDistanceOk = false;
          _isLightingOk = true;
          _isPoseOk = false;
        });
      }
    } catch (e) {
      debugPrint("Static image pose error: $e");
    }
  }

  /// Menghitung 4 indikator dari 33 titik sendi MediaPipe/ML Kit
  void _evaluatePose(
    Pose pose,
    double frameW,
    double frameH,
    bool lightingGood,
  ) {
    PoseLandmark? lm(PoseLandmarkType t) => pose.landmarks[t];

    final nose = lm(PoseLandmarkType.nose);
    final lShoulder = lm(PoseLandmarkType.leftShoulder);
    final rShoulder = lm(PoseLandmarkType.rightShoulder);
    final lElbow = lm(PoseLandmarkType.leftElbow);
    final rElbow = lm(PoseLandmarkType.rightElbow);
    final lHip = lm(PoseLandmarkType.leftHip);
    final rHip = lm(PoseLandmarkType.rightHip);
    final lAnkle = lm(PoseLandmarkType.leftAnkle);
    final rAnkle = lm(PoseLandmarkType.rightAnkle);

    // 1. Full body visible (kepala sampai mata kaki masuk frame)
    final bool hasTop = nose != null && nose.likelihood > 0.65;
    final bool hasShoulders =
        lShoulder != null &&
        rShoulder != null &&
        lShoulder.likelihood > 0.65 &&
        rShoulder.likelihood > 0.65;
    final bool hasHips =
        lHip != null &&
        rHip != null &&
        lHip.likelihood > 0.65 &&
        rHip.likelihood > 0.65;
    final bool hasAnkles =
        lAnkle != null &&
        rAnkle != null &&
        lAnkle.likelihood > 0.60 &&
        rAnkle.likelihood > 0.60;

    bool insideMargin = false;
    double bodyRatioH = 0.0;

    if (hasTop && hasAnkles) {
      final double topY = nose.y;
      final double bottomY = math.max(lAnkle.y, rAnkle.y);
      insideMargin = topY > frameH * 0.03 && bottomY < frameH * 0.97;
      bodyRatioH = (bottomY - topY) / frameH;
    }

    final bool fullBodyOk =
        hasTop && hasShoulders && hasHips && hasAnkles && insideMargin;

    // 2. Jarak ideal (2.0 - 3.0 m)
    double estMeters = 2.4;
    bool distanceOk = false;
    if (fullBodyOk && bodyRatioH > 0.1) {
      estMeters = (1.63 / bodyRatioH).clamp(0.8, 4.5);
      distanceOk = bodyRatioH >= 0.54 && bodyRatioH <= 0.82;
    } else if (hasTop && !hasAnkles) {
      estMeters = 1.1;
      distanceOk = false;
    }

    // 3. Pose (bahu & pinggul sejajar + lengan sedikit terbuka)
    bool poseOk = false;
    if (hasShoulders && hasHips && lElbow != null && rElbow != null) {
      final shoulderTilt = (lShoulder.y - rShoulder.y).abs() / frameH;
      final hipTilt = (lHip.y - rHip.y).abs() / frameH;
      final isUpright = shoulderTilt < 0.05 && hipTilt < 0.05;

      final leftArmAngle = _angleBetween(lHip, lShoulder, lElbow);
      final rightArmAngle = _angleBetween(rHip, rShoulder, rElbow);

      final bool armsSlightlyOpen =
          (leftArmAngle >= 12 && leftArmAngle <= 45) &&
          (rightArmAngle >= 12 && rightArmAngle <= 45);

      poseOk = isUpright && armsSlightlyOpen;
    }

    if (mounted) {
      setState(() {
        _isLightingOk = lightingGood;
        _isFullBodyVisible = fullBodyOk;
        _isDistanceOk = distanceOk;
        _estimatedDistanceMeters = estMeters;
        _isPoseOk = poseOk;
      });
    }
  }

  double _angleBetween(PoseLandmark a, PoseLandmark b, PoseLandmark c) {
    final radians =
        math.atan2(c.y - b.y, c.x - b.x) - math.atan2(a.y - b.y, a.x - b.x);
    double angle = (radians * 180.0 / math.pi).abs();
    if (angle > 180.0) angle = 360.0 - angle;
    return angle;
  }

  bool _checkLightingFromFrame(CameraImage image) {
    if (image.planes.isEmpty) return true;
    final Uint8List bytes = image.planes[0].bytes;
    if (bytes.isEmpty) return true;

    int sum = 0;
    int count = 0;
    for (int i = 0; i < bytes.length; i += 32) {
      sum += bytes[i];
      count++;
    }
    final double avgLuminance = count > 0 ? sum / count : 128.0;
    return avgLuminance >= 55.0;
  }

  InputImage? _convertCameraImage(CameraImage image) {
    if (_cameras == null || _cameras!.isEmpty) return null;
    final camera = _cameras![_selectedCameraIndex];
    final rotation = InputImageRotationValue.fromRawValue(
      camera.sensorOrientation,
    );
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    final plane = image.planes.first;
    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _flipCamera() async {
    if (_isLoading || _cameras == null || _cameras!.length < 2) return;

    setState(() {
      _activeImagePath = null;
      _isCameraInitialized = false;
    });

    final nextIndex = (_selectedCameraIndex + 1) % _cameras!.length;
    await _initCamera(nextIndex);
  }

  Future<void> _pickFromGallery() async {
    if (_isLoading) return;
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null && mounted) {
      if (_controller != null && _controller!.value.isStreamingImages) {
        await _controller!.stopImageStream();
      }
      setState(() {
        _activeImagePath = image.path;
      });
      await _analyzeStaticImage(image.path);
    }
  }

  Future<void> _takePicture() async {
    if (_isLoading) return;

    if (_activeImagePath == null &&
        (!_isCameraInitialized || _controller == null)) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      if (_activeImagePath == null &&
          _controller != null &&
          _controller!.value.isStreamingImages) {
        await _controller!.stopImageStream();
      }

      final String imagePath =
          _activeImagePath ?? (await _controller!.takePicture()).path;

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => LoadDataPage(
            gender: widget.gender,
            height: widget.height,
            weight: widget.weight,
            imagePath: imagePath,
          ),
        ),
      );
    } catch (e) {
      debugPrint("Failed to capture photo: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Map<String, String>? _getWarningMessage() {
    if (!_isLightingOk) {
      return {
        "title": "Low lighting",
        "desc": "Move to a brighter area or face a light source.",
      };
    }
    if (!_isFullBodyVisible) {
      return {
        "title": "Full body not visible",
        "desc": "Make sure your entire body from head to ankles is inside the frame.",
      };
    }
    if (!_isDistanceOk) {
      if (_estimatedDistanceMeters < 2.0) {
        return {
          "title":
              "Too close (${_estimatedDistanceMeters.toStringAsFixed(1)} m)",
          "desc": "Step back about one step. The ideal distance is 2–3 meters.",
        };
      } else {
        return {
          "title": "Too far (${_estimatedDistanceMeters.toStringAsFixed(1)} m)",
          "desc": "Step slightly closer to the camera so body points can be read clearly.",
        };
      }
    }
    if (!_isPoseOk) {
      return {
        "title": "Adjust your pose",
        "desc":
            "Stand straight facing forward with arms slightly open (15°–30°).",
      };
    }
    return null;
  }

  @override
  void dispose() {
    _controller?.dispose();
    _poseDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isFemale =
        widget.gender.toLowerCase().contains("female") ||
        widget.gender.toLowerCase().contains("wanita");
    final warning = _getWarningMessage();
    final bool allReady =
        _isFullBodyVisible && _isDistanceOk && _isLightingOk && _isPoseOk;

    return Scaffold(
      backgroundColor: const Color(0xFF1C140F),
      body: SafeArea(
        child: Column(
          children: [
            // --- 1. TOP HEADER ---
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: const BoxDecoration(
                      color: Color(0xFF2E231C),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Color(0xFFF6F1E9),
                        size: 20,
                      ),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const Expanded(
                    child: Column(
                      children: [
                        Text(
                          "Body Scan",
                          style: TextStyle(
                            color: Color(0xFFF6F1E9),
                            fontWeight: FontWeight.w800,
                            fontSize: 17,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          "Step 3 of 3 • Front view",
                          style: TextStyle(
                            color: Color(0xFFA39585),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),

            // --- 2. PILL BADGE ---
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF2E231C),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isFemale ? Icons.female_rounded : Icons.male_rounded,
                    color: const Color(0xFFF6F1E9),
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isFemale ? "Female body guide" : "Male body guide",
                    style: const TextStyle(
                      color: Color(0xFFF6F1E9),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // --- 3. CAMERA PREVIEW AREA ---
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    color: const Color(0xFF251B14),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (_activeImagePath != null)
                          Image.file(
                            File(_activeImagePath!),
                            fit: BoxFit.contain,
                          )
                        else if (_isCameraInitialized && _controller != null)
                          FittedBox(
                            fit: BoxFit.cover,
                            child: SizedBox(
                              width:
                                  _controller!.value.previewSize?.height ?? 1,
                              height:
                                  _controller!.value.previewSize?.width ?? 1,
                              child: CameraPreview(_controller!),
                            ),
                          )
                        else
                          const Center(
                            child: CircularProgressIndicator(
                              color: Color(0xFFD69849),
                            ),
                          ),

                        // Corner Brackets (Hijau saat semua syarat OK)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 36,
                            vertical: 84,
                          ),
                          child: CustomPaint(
                            painter: _CornerBracketPainter(
                              color: allReady
                                  ? const Color(0xFF6BBF73)
                                  : const Color(0xFFD69849),
                              strokeWidth: 4.0,
                              cornerLength: 28.0,
                            ),
                          ),
                        ),

                        // Floating Status Chips
                        Positioned(
                          top: 14,
                          left: 14,
                          right: 14,
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _buildStatusChip("Full body", _isFullBodyVisible),
                              _buildStatusChip(
                                _isDistanceOk
                                    ? "Distance OK"
                                    : "Distance ${_estimatedDistanceMeters.toStringAsFixed(1)} m",
                                _isDistanceOk,
                              ),
                              _buildStatusChip("Lighting", _isLightingOk),
                              _buildStatusChip("Pose", _isPoseOk),
                            ],
                          ),
                        ),

                        // Floating Warning Box / Ready Banner
                        Positioned(
                          bottom: 16,
                          left: 14,
                          right: 14,
                          child: warning != null
                              ? Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF4ECD8),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.warning_amber_rounded,
                                        color: Color(0xFF8C5828),
                                        size: 22,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              warning["title"]!,
                                              style: const TextStyle(
                                                color: Color(0xFF7A481D),
                                                fontWeight: FontWeight.w800,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              warning["desc"]!,
                                              style: const TextStyle(
                                                color: Color(0xFF5C4632),
                                                fontSize: 12,
                                                height: 1.35,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1F3824)
                                        .withOpacity(0.92),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: const Color(0xFF6BBF73),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        color: Color(0xFF6BBF73),
                                        size: 20,
                                      ),
                                      SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          "Position looks great! Tap the shutter button to capture.",
                                          style: TextStyle(
                                            color: Color(0xFFF6F1E9),
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                        ),

                        // Processing Overlay
                        if (_isLoading)
                          Container(
                            color: Colors.black.withOpacity(0.65),
                            child: const Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircularProgressIndicator(
                                    color: Color(0xFFD69849),
                                  ),
                                  SizedBox(height: 16),
                                  Text(
                                    "Processing Photo...",
                                    style: TextStyle(
                                      color: Color(0xFFF6F1E9),
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // --- 4. BOTTOM CONTROLS ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: _pickFromGallery,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E231C),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.photo_library_outlined,
                        color: Color(0xFFF6F1E9),
                        size: 22,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _takePicture,
                    child: Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: allReady
                              ? const Color(0xFF6BBF73)
                              : const Color(0xFF6B5A4E),
                          width: 3,
                        ),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isLoading
                              ? Colors.grey
                              : (allReady
                                    ? const Color(0xFF6BBF73)
                                    : const Color(0xFF4A3B31)),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _flipCamera,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2E231C),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.sync_rounded,
                        color: Color(0xFFF6F1E9),
                        size: 24,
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

  Widget _buildStatusChip(String label, bool isGood) {
    final Color activeColor = isGood
        ? const Color(0xFF2E6F3E)
        : const Color(0xFF7A271A);
    final Color borderColor = isGood
        ? const Color(0xFF6BBF73)
        : const Color(0xFFE06D53);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: activeColor.withOpacity(0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isGood ? Icons.check_circle_rounded : Icons.cancel_rounded,
            color: borderColor,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFF6F1E9),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CornerBracketPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double cornerLength;

  _CornerBracketPainter({
    required this.color,
    this.strokeWidth = 4.0,
    this.cornerLength = 28.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(
      Path()
        ..moveTo(0, cornerLength)
        ..lineTo(0, 0)
        ..lineTo(cornerLength, 0),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLength, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width, cornerLength),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - cornerLength)
        ..lineTo(0, size.height)
        ..lineTo(cornerLength, size.height),
      paint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLength, size.height)
        ..lineTo(size.width, size.height)
        ..lineTo(size.width, size.height - cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerBracketPainter oldDelegate) =>
      oldDelegate.color != color;
}
