import 'dart:io';
import 'package:camera/camera.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/ui_helpers.dart';
import '../../data/auth_repository.dart';

class StudentCardVerificationScreen extends StatefulWidget {
  const StudentCardVerificationScreen({super.key});

  @override
  State<StudentCardVerificationScreen> createState() =>
      _StudentCardVerificationScreenState();
}

class _StudentCardVerificationScreenState
    extends State<StudentCardVerificationScreen> {
  final AuthRepository _authRepo = AuthRepository();

  CameraController? _cameraController;
  CameraDescription? _camera;
  bool _isCameraInitialized = false;
  bool _isFlashOn = false;

  final BarcodeScanner _barcodeScanner =
      BarcodeScanner(formats: [BarcodeFormat.qrCode]);
  final FaceDetector _faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      performanceMode: FaceDetectorMode.accurate,
      minFaceSize: 0.03,
    ),
  );
  final TextRecognizer _textRecognizer =
      TextRecognizer(script: TextRecognitionScript.latin);

  bool _isProcessingFrame = false;
  bool _isCompleted = false;
  DateTime _lastFrameTime = DateTime.fromMillisecondsSinceEpoch(0);

  bool _qrOk = false;
  bool _textOk = false;
  bool _faceOk = false;
  String _statusText = 'Place your Student ID Card horizontally inside the frame';

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (mounted) {
          setState(() => _statusText = 'No camera found on this device.');
        }
        return;
      }

      _camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      _cameraController = CameraController(
        _camera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );

      await _cameraController!.initialize();
      await _cameraController!.setFocusMode(FocusMode.auto);

      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
      });

      await _cameraController!.startImageStream(_processCameraImage);
    } catch (e) {
      if (mounted) {
        setState(() => _statusText = 'Camera error: $e');
      }
    }
  }

  Future<void> _toggleFlash() async {
    if (_cameraController == null || !_isCameraInitialized) return;
    try {
      final next = !_isFlashOn;
      await _cameraController!.setFlashMode(
        next ? FlashMode.torch : FlashMode.off,
      );
      if (mounted) {
        setState(() => _isFlashOn = next);
      }
    } catch (_) {}
  }

  InputImage? _toInputImage(CameraImage image) {
    if (_camera == null) return null;
    final sensorOrientation = _camera!.sensorOrientation;
    final rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessingFrame || _isCompleted) return;
    final now = DateTime.now();
    if (now.difference(_lastFrameTime).inMilliseconds < 150) return;

    _isProcessingFrame = true;
    _lastFrameTime = now;

    try {
      final inputImage = _toInputImage(image);
      if (inputImage == null) return;

      // Run all 3 ML Kit checks in parallel for 3x faster detection
      final results = await Future.wait([
        _barcodeScanner.processImage(inputImage),
        _textRecognizer.processImage(inputImage),
        _faceDetector.processImage(inputImage),
      ]);
      final barcodes = results[0] as List<Barcode>;
      final recognizedText = results[1] as RecognizedText;
      final faces = results[2] as List<Face>;

      final upperText = recognizedText.text.toUpperCase();
      if (upperText.contains('PERMIS') || upperText.contains('CONDUIRE')) {
        if (mounted) {
          setState(() {
            _qrOk = false;
            _textOk = false;
            _faceOk = false;
            _statusText = 'Driving licenses are not accepted.';
          });
        }
        return;
      }

      // 1. QR Code check
      String? frameStudentId;
      final qrRegex = RegExp(r'progres\.mesrs\.dz/check/(\d{10,14})');
      for (final barcode in barcodes) {
        final raw = barcode.rawValue ?? '';
        final match = qrRegex.firstMatch(raw);
        if (match != null) {
          frameStudentId = match.group(1);
          break;
        }
      }

      // 2. Printed text must contain the SAME student ID + date or Latin name
      final normalizedDigits = recognizedText.text.replaceAll(RegExp(r'\s+'), '');
      final hasMatchingId =
          frameStudentId != null && normalizedDigits.contains(frameStudentId);
      final hasDate =
          RegExp(r'(19|20)\d{2}/\d{2}/\d{2}').hasMatch(recognizedText.text);
      final hasLatinName = RegExp(r'[A-Z]{3,}').hasMatch(upperText);

      final frameQrOk = frameStudentId != null;
      final frameTextOk = hasMatchingId && (hasDate || hasLatinName);
      final frameFaceOk = faces.isNotEmpty;

      if (mounted) {
        setState(() {
          _qrOk = frameQrOk;
          _textOk = frameTextOk;
          _faceOk = frameFaceOk;
          if (frameQrOk && frameTextOk && frameFaceOk) {
            _statusText = 'Card verified! Signing you in...';
          } else {
            _statusText =
                'Keep the entire card (QR + Info + Photo) inside the frame';
          }
        });
      }

      if (frameQrOk && frameTextOk && frameFaceOk && !_isCompleted) {
        _isCompleted = true;
        await _completeVerification(frameStudentId);
      }
    } catch (_) {
      // Ignore transient frame errors
    } finally {
      _isProcessingFrame = false;
    }
  }

  Future<void> _completeVerification(String studentId) async {
    try {
      await _cameraController?.stopImageStream();
    } catch (_) {}

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final error = await _authRepo.completeStudentVerification(
      uid: user.uid,
      studentId: studentId,
    );

    if (!mounted) return;
    if (error != null) {
      _isCompleted = false;
      UIHelpers.showSnackBar(
        context,
        error,
        backgroundColor: Colors.redAccent,
      );
      try {
        await _cameraController?.startImageStream(_processCameraImage);
      } catch (_) {}
      return;
    }

    HapticFeedback.mediumImpact();
    UIHelpers.showSnackBar(
      context,
      'Student card verified!',
      backgroundColor: AppColors.primary,
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _barcodeScanner.close();
    _faceDetector.close();
    _textRecognizer.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final cardWidth = screenWidth * 0.86;
    final cardHeight = screenHeight * 0.56;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        title: const Text(
          'Scan Student Card',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: _isFlashOn ? Colors.amber : Colors.white,
            ),
            onPressed: _toggleFlash,
            tooltip: 'Toggle Flash',
          ),
          TextButton(
            onPressed: () => _authRepo.signOut(),
            child: const Text(
              'Sign out',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_isCameraInitialized && _cameraController != null)
            CameraPreview(_cameraController!)
          else
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),

          // Horizontal Card Frame Overlay
          Center(
            child: Container(
              width: cardWidth,
              height: cardHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: (_qrOk && _textOk && _faceOk)
                      ? Colors.greenAccent
                      : AppColors.primary,
                  width: 3,
                ),
              ),
            ),
          ),

          // Live status & checklist at bottom
          Positioned(
            left: 24,
            right: 24,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _statusText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildCheckChip('QR Code', _qrOk),
                      _buildCheckChip('Card Info', _textOk),
                      _buildCheckChip('Photo', _faceOk),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckChip(String label, bool done) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          color: done ? Colors.greenAccent : Colors.white54,
          size: 16,
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            color: done ? Colors.greenAccent : Colors.white70,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
