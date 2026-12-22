import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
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

  bool _isFullBodyVisible = true;
  bool _isDistanceOk = false;
  bool _isLightingOk = true;
  bool _isPoseOk = true;
  double _estimatedDistanceMeters = 1.0;

  @override
  void initState() {
    super.initState();
    _activeImagePath = widget.initialImagePath;
    if (_activeImagePath == null) {
      _initCamera();
    } else {
      _isFullBodyVisible = true;
      _isDistanceOk = true;
      _isLightingOk = true;
      _isPoseOk = true;
    }
  }

  Future<void> _initCamera([int cameraIndex = 0]) async {
    try {
      _cameras ??= await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        if (_controller != null) {
          await _controller!.dispose();
        }

        _selectedCameraIndex = cameraIndex % _cameras!.length;
        _controller = CameraController(
          _cameras![_selectedCameraIndex],
          ResolutionPreset.high,
          enableAudio: false,
        );

        await _controller!.initialize();
        if (!mounted) return;

        setState(() {
          _isCameraInitialized = true;
        });
      }
    } catch (e) {
      debugPrint("Camera initialization error: $e");
    }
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
      setState(() {
        _activeImagePath = image.path;
        _isFullBodyVisible = true;
        _isDistanceOk = true;
        _isLightingOk = true;
        _isPoseOk = true;
      });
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
    if (!_isFullBodyVisible) {
      return {
        "title": "Full body not visible",
        "desc":
            "Make sure your entire body from head to ankles is inside the frame.",
      };
    }
    if (!_isDistanceOk) {
      if (_estimatedDistanceMeters < 2.0) {
        return {
          "title": "Too close",
          "desc":
              "Step back about one step. The ideal distance is 2–3 meters.",
        };
      } else {
        return {
          "title": "Too far",
          "desc":
              "Step slightly closer to the camera so body points can be read clearly.",
        };
      }
    }
    if (!_isLightingOk) {
      return {
        "title": "Low lighting",
        "desc": "Move to a brighter area or face a light source.",
      };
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isFemale =
        widget.gender.toLowerCase().contains("female") ||
        widget.gender.toLowerCase().contains("wanita");
    final warning = _getWarningMessage();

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

                        // Golden Corner Brackets
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 36,
                            vertical: 84,
                          ),
                          child: CustomPaint(
                            painter: _CornerBracketPainter(
                              color: const Color(0xFFD69849),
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

                        // Floating Warning Box
                        if (warning != null)
                          Positioned(
                            bottom: 16,
                            left: 14,
                            right: 14,
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF4ECD8),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                          color: const Color(0xFF6B5A4E),
                          width: 3,
                        ),
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isLoading
                              ? Colors.grey
                              : const Color(0xFF4A3B31),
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFF17110D).withOpacity(0.85),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isGood ? Icons.check : Icons.close,
            color: isGood ? const Color(0xFF6BBF73) : const Color(0xFFE06D53),
            size: 13,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFF6F1E9),
              fontSize: 11,
              fontWeight: FontWeight.w600,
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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}