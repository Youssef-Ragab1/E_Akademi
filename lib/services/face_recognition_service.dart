import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import '../utils/constants.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Face Recognition Service
/// On-device face detection (ML Kit) + face embedding (ArcFace TFLite).
/// All biometric processing happens locally — no external API calls.
/// ═══════════════════════════════════════════════════════════════════════

class FaceRecognitionService {
  // ─── State ───────────────────────────────────────────────────
  Interpreter? _interpreter;
  FaceDetector? _faceDetector;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  // ─── Model Constants ────────────────────────────────────────
  static const int _inputSize = 112; // ArcFace input: 112x112
  static const int _embeddingSize = AppConstants.faceEmbeddingSize; // 512
  static const String _modelPath = 'assets/models/mobilefacenet.tflite';

  // ─── Face Quality Thresholds ────────────────────────────────
  static const double _maxHeadAngleY = 15.0; // Max left/right rotation
  static const double _maxHeadAngleZ = 15.0; // Max tilt
  static const double _minFaceSizeRatio = 0.15; // Min face/image ratio

  // ═══════════════════════════════════════════════════════════════
  // INITIALIZATION
  // ═══════════════════════════════════════════════════════════════

  /// Initialize the face recognition service.
  /// Loads the TFLite model and sets up ML Kit face detector.
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Load ArcFace TFLite model
      _interpreter = await Interpreter.fromAsset(
        _modelPath,
      );
      debugPrint('FaceRecognition: TFLite model loaded');

      // Initialize ML Kit Face Detector
      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          performanceMode: FaceDetectorMode.accurate,
          enableLandmarks: true,
          enableContours: false,
          minFaceSize: 0.3,
        ),
      );
      debugPrint('FaceRecognition: ML Kit face detector initialized');

      _isInitialized = true;
      debugPrint('FaceRecognition: Service initialized successfully');
    } catch (e) {
      debugPrint('FaceRecognition: Initialization error - $e');
      _isInitialized = false;
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // FACE DETECTION
  // ═══════════════════════════════════════════════════════════════

  /// Detect a face in the given image using ML Kit.
  /// Returns the first valid face, or null if no suitable face is found.
  Future<Face?> detectFace(InputImage image) async {
    _ensureInitialized();

    try {
      final faces = await _faceDetector!.processImage(image);

      if (faces.isEmpty) {
        debugPrint('FaceRecognition: No faces detected');
        return null;
      }

      // Return the first (largest) face
      return faces.first;
    } catch (e) {
      debugPrint('FaceRecognition: Detection error - $e');
      return null;
    }
  }

  /// Detect face and validate quality in one step.
  /// Returns a FaceDetectionResult with the face and quality info.
  Future<FaceDetectionResult> detectAndValidateFace(
    InputImage image, {
    int? imageWidth,
    int? imageHeight,
  }) async {
    _ensureInitialized();

    try {
      final faces = await _faceDetector!.processImage(image);

      if (faces.isEmpty) {
        return FaceDetectionResult(
          face: null,
          isValid: false,
          message: 'noFaceDetected',
        );
      }

      final face = faces.first;

      // Validate face quality
      final validation = validateFaceQuality(
        face,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
      );

      return FaceDetectionResult(
        face: face,
        isValid: validation.isValid,
        message: validation.message,
      );
    } catch (e) {
      debugPrint('FaceRecognition: Detection/validation error - $e');
      return FaceDetectionResult(
        face: null,
        isValid: false,
        message: 'faceDetectionError',
      );
    }
  }

  /// Validate face quality: pose, size, landmarks.
  FaceQualityResult validateFaceQuality(
    Face face, {
    int? imageWidth,
    int? imageHeight,
  }) {
    // Check head rotation (Y-axis: left/right)
    final headAngleY = face.headEulerAngleY ?? 0;
    if (headAngleY.abs() > _maxHeadAngleY) {
      return FaceQualityResult(
        isValid: false,
        message: headAngleY > 0
            ? 'lookStraightRight'
            : 'lookStraightLeft',
      );
    }

    // Check head tilt (Z-axis: tilt)
    final headAngleZ = face.headEulerAngleZ ?? 0;
    if (headAngleZ.abs() > _maxHeadAngleZ) {
      return FaceQualityResult(
        isValid: false,
        message: 'keepHeadStraight',
      );
    }

    // Check face size relative to image
    if (imageWidth != null && imageHeight != null) {
      final faceArea =
          face.boundingBox.width * face.boundingBox.height;
      final imageArea = imageWidth * imageHeight;
      final ratio = faceArea / imageArea;

      if (ratio < _minFaceSizeRatio) {
        return FaceQualityResult(
          isValid: false,
          message: 'moveCameraCloser',
        );
      }
    }

    return FaceQualityResult(
      isValid: true,
      message: 'facePositionGood',
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // FACE EMBEDDING GENERATION
  // ═══════════════════════════════════════════════════════════════

  /// Generate a 512-dimensional face embedding from a cropped face image.
  /// The image is preprocessed (resize to 112x112, normalize to [-1,1])
  /// and fed through the ArcFace TFLite model.
  Future<List<double>> generateEmbedding(img.Image faceImage) async {
    _ensureInitialized();

    try {
      // Preprocess: resize to 112x112
      final resized = img.copyResize(
        faceImage,
        width: _inputSize,
        height: _inputSize,
        interpolation: img.Interpolation.linear,
      );

      // Convert to input tensor: [1, 112, 112, 3] normalized to [-1, 1]
      final input = _imageToFloat32List(resized);

      // Prepare output tensor: [1, 512]
      final output = List.filled(_embeddingSize, 0.0).reshape([1, _embeddingSize]);

      // Run inference
      _interpreter!.run(input, output);

      // Extract and L2-normalize the embedding
      final embedding = List<double>.from(output[0] as List);
      final normalized = _l2Normalize(embedding);

      debugPrint(
        'FaceRecognition: Embedding generated '
        '(dim: ${normalized.length})',
      );
      return normalized;
    } catch (e) {
      debugPrint('FaceRecognition: Embedding generation error - $e');
      rethrow;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // FACE COMPARISON
  // ═══════════════════════════════════════════════════════════════

  /// Calculate cosine similarity between two face embeddings.
  /// Returns a value between 0.0 (different) and 1.0 (identical).
  /// A score > 0.95 indicates the same person.
  double compareFaces(List<double> embedding1, List<double> embedding2) {
    if (embedding1.length != embedding2.length) {
      debugPrint('FaceRecognition: Embedding dimension mismatch');
      return 0.0;
    }

    double dotProduct = 0.0;
    double norm1 = 0.0;
    double norm2 = 0.0;

    for (int i = 0; i < embedding1.length; i++) {
      dotProduct += embedding1[i] * embedding2[i];
      norm1 += embedding1[i] * embedding1[i];
      norm2 += embedding2[i] * embedding2[i];
    }

    if (norm1 == 0.0 || norm2 == 0.0) return 0.0;

    final similarity = dotProduct / (math.sqrt(norm1) * math.sqrt(norm2));

    // Clamp to [0, 1] (cosine similarity can be slightly negative)
    return similarity.clamp(0.0, 1.0);
  }

  /// Compare a new embedding against all reference embeddings.
  /// Returns the BEST (highest) similarity score.
  double getBestMatch(
    List<double> newEmbedding,
    List<List<double>> referenceEmbeddings,
  ) {
    if (referenceEmbeddings.isEmpty) return 0.0;

    double bestScore = 0.0;
    for (final ref in referenceEmbeddings) {
      final score = compareFaces(newEmbedding, ref);
      if (score > bestScore) {
        bestScore = score;
      }
    }

    debugPrint(
      'FaceRecognition: Best match score = '
      '${(bestScore * 100).toStringAsFixed(1)}% '
      '(from ${referenceEmbeddings.length} references)',
    );
    return bestScore;
  }

  /// Validate that a batch of embeddings belong to the same person.
  /// Compares every embedding against the first one (the "anchor").
  /// Returns a list of booleans — true = same person as anchor.
  List<bool> validateBatchSamePerson(
    List<List<double>> embeddings, {
    double threshold = 0.65,
  }) {
    if (embeddings.isEmpty) return [];
    if (embeddings.length == 1) return [true];

    final anchor = embeddings[0];
    final results = <bool>[];

    for (int i = 0; i < embeddings.length; i++) {
      if (i == 0) {
        results.add(true); // Anchor is always valid
        continue;
      }
      final score = compareFaces(anchor, embeddings[i]);
      final isSame = score >= threshold;
      debugPrint(
        'FaceRecognition: Batch validation [$i] = '
        '${(score * 100).toStringAsFixed(1)}% '
        '(${isSame ? "SAME" : "DIFFERENT"})',
      );
      results.add(isSame);
    }

    final accepted = results.where((r) => r).length;
    debugPrint(
      'FaceRecognition: Batch result: $accepted/${embeddings.length} accepted',
    );
    return results;
  }

  // ═══════════════════════════════════════════════════════════════
  // IMAGE PROCESSING UTILITIES
  // ═══════════════════════════════════════════════════════════════

  /// Crop the face from the full image using ML Kit bounding box.
  /// Adds 20% padding around the detected face for better recognition.
  img.Image cropFace(img.Image fullImage, Face face) {
    final box = face.boundingBox;

    // Add 20% padding
    final padX = (box.width * 0.2).toInt();
    final padY = (box.height * 0.2).toInt();

    final x = (box.left.toInt() - padX).clamp(0, fullImage.width - 1);
    final y = (box.top.toInt() - padY).clamp(0, fullImage.height - 1);
    final w = (box.width.toInt() + padX * 2)
        .clamp(1, fullImage.width - x);
    final h = (box.height.toInt() + padY * 2)
        .clamp(1, fullImage.height - y);

    return img.copyCrop(fullImage, x: x, y: y, width: w, height: h);
  }

  /// Convert a CameraImage (YUV420/NV21) to an img.Image for processing.
  /// Handles both Android (YUV420) and iOS (BGRA8888) formats.
  img.Image convertCameraImage(CameraImage cameraImage) {
    if (cameraImage.format.group == ImageFormatGroup.yuv420) {
      return _convertYUV420ToImage(cameraImage);
    } else if (cameraImage.format.group == ImageFormatGroup.bgra8888) {
      return _convertBGRA8888ToImage(cameraImage);
    } else {
      throw Exception(
        'Unsupported camera image format: ${cameraImage.format.group}',
      );
    }
  }

  /// Convert a CameraImage to InputImage for ML Kit.
  InputImage? convertCameraImageToInputImage(
    CameraImage cameraImage,
    CameraDescription camera,
    DeviceOrientation deviceOrientation,
  ) {
    try {
      // Determine rotation based on camera sensor and device orientation
      final sensorOrientation = camera.sensorOrientation;
      InputImageRotation rotation;

      if (defaultTargetPlatform == TargetPlatform.android) {
        final rotationCompensation =
            _getRotationCompensation(sensorOrientation, deviceOrientation);
        rotation = _intToRotation(rotationCompensation);
      } else {
        // iOS: use sensor orientation directly
        rotation = _intToRotation(sensorOrientation);
      }

      // Get image format
      final format = InputImageFormat.nv21;

      // For NV21 on Android, the first plane contains the complete buffer
      // on most devices. Use it directly instead of concatenating planes.
      final plane = cameraImage.planes.first;
      final Uint8List bytes = plane.bytes;

      final metadata = InputImageMetadata(
        size: Size(
          cameraImage.width.toDouble(),
          cameraImage.height.toDouble(),
        ),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      );

      return InputImage.fromBytes(
        bytes: bytes,
        metadata: metadata,
      );
    } catch (e) {
      debugPrint('FaceRecognition: Camera image conversion error - $e');
      return null;
    }
  }

  /// Convert XFile (captured photo) to InputImage for ML Kit.
  InputImage convertXFileToInputImage(String filePath) {
    return InputImage.fromFilePath(filePath);
  }

  /// Convert an XFile image to img.Image for embedding generation.
  Future<img.Image?> loadImageFromFile(String filePath) async {
    try {
      final bytes = await XFile(filePath).readAsBytes();
      return img.decodeImage(bytes);
    } catch (e) {
      debugPrint('FaceRecognition: Load image error - $e');
      return null;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // CLEANUP
  // ═══════════════════════════════════════════════════════════════

  /// Release all resources.
  void dispose() {
    _interpreter?.close();
    _faceDetector?.close();
    _interpreter = null;
    _faceDetector = null;
    _isInitialized = false;
    debugPrint('FaceRecognition: Service disposed');
  }

  // ═══════════════════════════════════════════════════════════════
  // PRIVATE HELPERS
  // ═══════════════════════════════════════════════════════════════

  void _ensureInitialized() {
    if (!_isInitialized) {
      throw StateError(
        'FaceRecognitionService not initialized. Call initialize() first.',
      );
    }
  }

  /// Convert img.Image to Float32 input tensor normalized to [-1, 1].
  /// Output shape: [1, 112, 112, 3]
  List<List<List<List<double>>>> _imageToFloat32List(img.Image image) {
    final result = List.generate(
      1,
      (_) => List.generate(
        _inputSize,
        (y) => List.generate(
          _inputSize,
          (x) {
            final pixel = image.getPixel(x, y);
            return [
              (pixel.r / 127.5) - 1.0, // R: normalize to [-1, 1]
              (pixel.g / 127.5) - 1.0, // G
              (pixel.b / 127.5) - 1.0, // B
            ];
          },
        ),
      ),
    );
    return result;
  }

  /// L2-normalize a vector so its magnitude equals 1.
  List<double> _l2Normalize(List<double> vector) {
    double sumSquares = 0.0;
    for (final v in vector) {
      sumSquares += v * v;
    }

    final norm = math.sqrt(sumSquares);
    if (norm == 0) return vector;

    return vector.map((v) => v / norm).toList();
  }

  /// Convert YUV420 camera image to img.Image.
  img.Image _convertYUV420ToImage(CameraImage cameraImage) {
    final width = cameraImage.width;
    final height = cameraImage.height;

    final yPlane = cameraImage.planes[0];
    final uPlane = cameraImage.planes[1];
    final vPlane = cameraImage.planes[2];

    final image = img.Image(width: width, height: height);

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final yIndex = y * yPlane.bytesPerRow + x;
        final uvIndex = (y ~/ 2) * uPlane.bytesPerRow + (x ~/ 2);

        final yValue = yPlane.bytes[yIndex];
        final uValue = uPlane.bytes[uvIndex];
        final vValue = vPlane.bytes[uvIndex];

        // YUV to RGB conversion
        final r = (yValue + 1.370705 * (vValue - 128)).round().clamp(0, 255);
        final g = (yValue -
                0.337633 * (uValue - 128) -
                0.698001 * (vValue - 128))
            .round()
            .clamp(0, 255);
        final b = (yValue + 1.732446 * (uValue - 128)).round().clamp(0, 255);

        image.setPixelRgb(x, y, r, g, b);
      }
    }

    return image;
  }

  /// Convert BGRA8888 camera image (iOS) to img.Image.
  img.Image _convertBGRA8888ToImage(CameraImage cameraImage) {
    final width = cameraImage.width;
    final height = cameraImage.height;
    final plane = cameraImage.planes[0];

    final image = img.Image(width: width, height: height);

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final index = y * plane.bytesPerRow + x * 4;
        final b = plane.bytes[index];
        final g = plane.bytes[index + 1];
        final r = plane.bytes[index + 2];
        // alpha at index + 3 ignored

        image.setPixelRgb(x, y, r, g, b);
      }
    }

    return image;
  }

  /// Concatenate YUV planes into a single byte buffer.
  /// Handles different device plane configurations (1, 2, or 3 planes).
  // ignore: unused_element
  Uint8List _concatenateYUVPlanes(CameraImage image) {
    // Some devices provide all data in a single plane
    if (image.planes.length == 1) {
      return image.planes[0].bytes;
    }

    // Two planes: Y + interleaved VU (common NV21 layout)
    if (image.planes.length == 2) {
      final yPlane = image.planes[0];
      final vuPlane = image.planes[1];
      final result = Uint8List(yPlane.bytes.length + vuPlane.bytes.length);
      result.setRange(0, yPlane.bytes.length, yPlane.bytes);
      result.setRange(
        yPlane.bytes.length,
        result.length,
        vuPlane.bytes,
      );
      return result;
    }

    // Three planes: Y + U + V (standard YUV420)
    final yPlane = image.planes[0];
    final uPlane = image.planes[1];
    final vPlane = image.planes[2];

    final ySize = yPlane.bytes.length;
    final uSize = uPlane.bytes.length;
    final vSize = vPlane.bytes.length;

    final nv21 = Uint8List(ySize + uSize + vSize);

    // Copy Y plane
    nv21.setRange(0, ySize, yPlane.bytes);

    // Interleave V and U for NV21 format
    int offset = ySize;
    for (int i = 0; i < vSize; i++) {
      nv21[offset++] = vPlane.bytes[i];
      if (i < uSize) {
        nv21[offset++] = uPlane.bytes[i];
      }
    }

    return nv21;
  }

  /// Calculate rotation compensation for Android cameras.
  int _getRotationCompensation(
    int sensorOrientation,
    DeviceOrientation deviceOrientation,
  ) {
    int deviceRotation;
    switch (deviceOrientation) {
      case DeviceOrientation.portraitUp:
        deviceRotation = 0;
        break;
      case DeviceOrientation.landscapeLeft:
        deviceRotation = 90;
        break;
      case DeviceOrientation.portraitDown:
        deviceRotation = 180;
        break;
      case DeviceOrientation.landscapeRight:
        deviceRotation = 270;
        break;
    }

    // Compensate for sensor orientation
    return (sensorOrientation - deviceRotation + 360) % 360;
  }

  /// Convert rotation degrees to InputImageRotation enum.
  InputImageRotation _intToRotation(int rotation) {
    switch (rotation) {
      case 0:
        return InputImageRotation.rotation0deg;
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Result Models
// ═══════════════════════════════════════════════════════════════════════

/// Result of face detection with quality validation.
class FaceDetectionResult {
  final Face? face;
  final bool isValid;
  final String message;

  const FaceDetectionResult({
    required this.face,
    required this.isValid,
    required this.message,
  });
}

/// Result of face quality validation.
class FaceQualityResult {
  final bool isValid;
  final String message;

  const FaceQualityResult({
    required this.isValid,
    required this.message,
  });
}
