import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../utils/translation_helper.dart';
import '../../providers/auth_provider.dart';
import '../../services/face_recognition_service.dart';
import '../../services/firestore_service.dart';
import '../../services/storage_service.dart';
import 'student_home_screen.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Selfie Verification Screen
/// Second step of attendance: captures a selfie and compares against
/// the student's registered face embeddings using on-device ArcFace.
/// ═══════════════════════════════════════════════════════════════════════

class SelfieVerificationScreen extends StatefulWidget {
  final String sessionId;
  final String courseId;
  final String recordId;

  const SelfieVerificationScreen({
    super.key,
    required this.sessionId,
    required this.courseId,
    required this.recordId,
  });

  @override
  State<SelfieVerificationScreen> createState() =>
      _SelfieVerificationScreenState();
}

class _SelfieVerificationScreenState extends State<SelfieVerificationScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  // ─── Controllers & Services ──────────────────────────────
  CameraController? _cameraController;
  final FaceRecognitionService _faceService = FaceRecognitionService();
  final FirestoreService _firestoreService = FirestoreService();
  final StorageService _storageService = StorageService();

  // ─── State ───────────────────────────────────────────────
  bool _isInitializing = true;
  bool _isCameraReady = false;
  bool _isProcessing = false;
  bool _isFaceDetected = false;
  String _faceStatus = '';
  String? _initError;
  String _processingMessage = '';

  // Verification result
  _VerificationResult? _result;

  // Attempt tracking
  int _attemptCount = 0;
  static const int _maxAttempts = 3;

  // Face detection throttle
  bool _isDetecting = false;

  // Animations
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  late AnimationController _resultController;
  late Animation<double> _resultScale;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _resultController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _resultScale = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _resultController, curve: Curves.elasticOut),
    );

    _initializeServices();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
    _resultController.dispose();
    _cameraController?.dispose();
    _faceService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _cameraController?.dispose();
    } else if (state == AppLifecycleState.resumed && _result == null) {
      _initializeCamera();
    }
  }

  // ═══════════════════════════════════════════════════════════
  // INITIALIZATION
  // ═══════════════════════════════════════════════════════════

  Future<void> _initializeServices() async {
    try {
      await _faceService.initialize();
      await _initializeCamera();

      if (mounted) {
        setState(() {
          _isInitializing = false;
          _faceStatus = context.tr('pointCameraToFace');
        });
      }
    } catch (e) {
      debugPrint('SelfieVerification: Init error - $e');
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _initError = context.trf('initFailed', {'error': e.toString()});
        });
      }
    }
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();

      CameraDescription? frontCamera;
      for (final camera in cameras) {
        if (camera.lensDirection == CameraLensDirection.front) {
          frontCamera = camera;
          break;
        }
      }

      if (frontCamera == null && cameras.isNotEmpty) {
        frontCamera = cameras.first;
      }

      if (frontCamera == null) {
        throw Exception(context.tr('noCameraAvailable'));
      }

      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );

      await _cameraController!.initialize();
      await _cameraController!.lockCaptureOrientation(
        DeviceOrientation.portraitUp,
      );

      if (mounted) {
        setState(() => _isCameraReady = true);
        _startFaceDetection();
      }
    } catch (e) {
      debugPrint('SelfieVerification: Camera init error - $e');
      if (mounted) {
        setState(() {
          _initError = context.tr('cameraOpenFailed');
        });
      }
    }
  }

  // ═══════════════════════════════════════════════════════════
  // LIVE FACE DETECTION
  // ═══════════════════════════════════════════════════════════

  void _startFaceDetection() {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    _cameraController!.startImageStream((CameraImage image) {
      if (_isDetecting || _isProcessing || _result != null) return;
      _isDetecting = true;

      _processCameraFrame(image).then((_) {
        _isDetecting = false;
      });
    });
  }

  Future<void> _processCameraFrame(CameraImage cameraImage) async {
    try {
      final camera = _cameraController!.description;
      final inputImage = _faceService.convertCameraImageToInputImage(
        cameraImage,
        camera,
        DeviceOrientation.portraitUp,
      );

      if (inputImage == null) return;

      final result = await _faceService.detectAndValidateFace(
        inputImage,
        imageWidth: cameraImage.width,
        imageHeight: cameraImage.height,
      );

      if (mounted && !_isProcessing && _result == null) {
        setState(() {
          _isFaceDetected = result.isValid;
          _faceStatus = result.message;
        });
      }
    } catch (_) {
      // Silently ignore frame errors
    }
  }

  // ═══════════════════════════════════════════════════════════
  // CAPTURE & VERIFY
  // ═══════════════════════════════════════════════════════════

  Future<void> _captureAndVerify() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _isProcessing) {
      return;
    }

    try {
      // Capture provider ref before async gap
      final authProvider = Provider.of<AuthProvider>(context, listen: false);

      // Stop stream and capture
      await _cameraController!.stopImageStream();
      setState(() => _isProcessing = true);

      _updateProcessing(context.tr('capturingPhoto'));
      final XFile image = await _cameraController!.takePicture();

      _attemptCount++;

      // Step 1: Load image
      _updateProcessing(context.tr('uploadingPhoto'));
      final imgFile = await _faceService.loadImageFromFile(image.path);
      if (imgFile == null) {
        throw Exception(context.tr('uploadFailed'));
      }

      // Step 2: Detect face
      _updateProcessing(context.tr('detectingFace'));
      final inputImage = _faceService.convertXFileToInputImage(image.path);
      final face = await _faceService.detectFace(inputImage);
      if (face == null) {
        throw _NoFaceException();
      }

      // Step 3: Crop face
      _updateProcessing(context.tr('processingFace'));
      final croppedFace = _faceService.cropFace(imgFile, face);

      // Step 4: Generate embedding
      _updateProcessing(context.tr('creatingEmbedding'));
      final embedding = await _faceService.generateEmbedding(croppedFace);

      // Step 5: Fetch reference embeddings
      _updateProcessing(context.tr('comparingFace'));
      final user = authProvider.currentUser;

      if (user == null || user.faceEmbeddings.isEmpty) {
        throw Exception(context.tr('noReferenceFound'));
      }

      // Step 6: Compare with all references
      final bestScore = _faceService.getBestMatch(
        embedding,
        user.faceEmbeddings,
      );

      debugPrint(
        'SelfieVerification: Best score = '
        '${(bestScore * 100).toStringAsFixed(1)}%',
      );

      if (bestScore > AppConstants.minConfidenceScore) {
        // ── SUCCESS ──
        await _handleSuccess(
          score: bestScore,
          embedding: embedding,
          imageBytes: await image.readAsBytes(),
          user: user,
          authProvider: authProvider,
        );
      } else {
        // ── FAILURE ──
        await _handleFailure(score: bestScore);
      }
    } on _NoFaceException {
      _showRetryError(context.tr('noFaceDetected'));
    } catch (e) {
      debugPrint('SelfieVerification: Error - $e');
      _showRetryError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // ═══════════════════════════════════════════════════════════
  // SUCCESS HANDLER
  // ═══════════════════════════════════════════════════════════

  Future<void> _handleSuccess({
    required double score,
    required List<double> embedding,
    required Uint8List imageBytes,
    required dynamic user,
    required AuthProvider authProvider,
  }) async {
    try {
      // Update attendance record
      _updateProcessing(context.tr('loading'));
      final attendance = await _firestoreService.getAttendance(widget.recordId);
      if (attendance != null) {
        await _firestoreService.updateAttendance(
          attendance.copyWith(
            faceVerified: true,
            confidenceScore: score,
            status: AppConstants.statusPresent,
          ),
        );
      }

      // Increment session attendee count
      await _firestoreService.incrementAttendeeCount(widget.sessionId);

      // Update reference embeddings (FIFO if at limit)
      _updateProcessing(context.tr('loading'));
      final embeddings = List<List<double>>.from(user.faceEmbeddings);
      final imageUrls = List<String>.from(user.faceImageUrls);

      // FIFO eviction if at max
      if (embeddings.length >= AppConstants.maxReferencePhotos) {
        embeddings.removeAt(0);
        if (imageUrls.isNotEmpty) {
          final oldUrl = imageUrls.removeAt(0);
          // Delete old image from Storage (fire and forget)
          _storageService.deleteFaceImage(user.uid, oldUrl);
        }
      }

      // Upload new face image
      final newUrl = await _storageService.uploadFaceImage(
        user.uid,
        imageBytes,
        embeddings.length,
      );

      embeddings.add(embedding);
      imageUrls.add(newUrl);

      // Save to Firestore
      await _firestoreService.updateFaceData(
        user.uid,
        embeddings,
        imageUrls,
      );

      // Refresh user
      await authProvider.refreshUser();
    } catch (e) {
      debugPrint('SelfieVerification: Post-success update error - $e');
      // Attendance is still marked present even if embedding update fails
    }

    // Show success UI
    if (mounted) {
      setState(() {
        _isProcessing = false;
        _result = _VerificationResult(
          success: true,
          score: score,
        );
      });
      _resultController.forward();
      HapticFeedback.heavyImpact();

      // Auto-navigate after 2 seconds
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) _navigateToHome();
      });
    }
  }

  // ═══════════════════════════════════════════════════════════
  // FAILURE HANDLER
  // ═══════════════════════════════════════════════════════════

  Future<void> _handleFailure({required double score}) async {
    try {
      // Update attendance record
      final attendance = await _firestoreService.getAttendance(widget.recordId);
      if (attendance != null) {
        await _firestoreService.updateAttendance(
          attendance.copyWith(
            faceVerified: false,
            confidenceScore: score,
            status: AppConstants.statusFailedFace,
          ),
        );
      }
    } catch (e) {
      debugPrint('SelfieVerification: Failure update error - $e');
    }

    if (mounted) {
      setState(() {
        _isProcessing = false;
        _result = _VerificationResult(
          success: false,
          score: score,
        );
      });
      _resultController.forward();
      HapticFeedback.heavyImpact();
    }
  }

  // ═══════════════════════════════════════════════════════════
  // RETRY & NAVIGATION
  // ═══════════════════════════════════════════════════════════

  void _showRetryError(String message) {
    if (mounted) {
      setState(() => _isProcessing = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: const TextStyle(color: AppColors.textPrimary),
          ),
          backgroundColor: AppColors.card,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
            side: const BorderSide(color: AppColors.error),
          ),
          margin: const EdgeInsets.all(AppConstants.paddingMd),
          duration: const Duration(seconds: 3),
        ),
      );

      // Restart detection
      _startFaceDetection();
    }
  }

  void _retryVerification() {
    _resultController.reset();
    setState(() {
      _result = null;
      _isFaceDetected = false;
      _faceStatus = context.tr('pointCameraToFace');
    });
    _startFaceDetection();
  }

  void _navigateToHome() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const StudentHomeScreen()),
      (route) => false,
    );
  }

  Future<void> _cancel() async {
    // Delete the pending attendance record
    try {
      final attendance =
          await _firestoreService.getAttendance(widget.recordId);
      if (attendance != null && attendance.isPending) {
        await _firestoreService.updateAttendance(
          attendance.copyWith(status: AppConstants.statusFailedFace),
        );
      }
    } catch (_) {}

    if (mounted) Navigator.of(context).pop();
  }

  void _updateProcessing(String message) {
    if (mounted) setState(() => _processingMessage = message);
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    // Show result screen
    if (_result != null) return _buildResultScreen();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: _cancel,
          icon: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMd,
              ),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.close_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
        ),
        title: Text(context.tr('faceRegistration')),
        centerTitle: true,
      ),
      body: _isInitializing
          ? _buildLoading()
          : _initError != null
              ? _buildError()
              : Stack(
                  children: [
                    _buildMainContent(),
                    if (_isProcessing) _buildProcessingOverlay(),
                  ],
                ),
    );
  }

  // ─── Loading ─────────────────────────────────────────────

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 24),
          Text(
            context.tr('initializingCamera'),
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  // ─── Error ───────────────────────────────────────────────

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingLg),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                size: 40,
                color: AppColors.error,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _initError!,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _isInitializing = true;
                  _initError = null;
                });
                _initializeServices();
              },
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.tr('tryAgain')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMd,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Main Content ────────────────────────────────────────

  Widget _buildMainContent() {
    return SafeArea(
      child: Column(
        children: [
          // Step indicator
          _buildStepIndicator(),

          const SizedBox(height: 12),

          // Camera preview
          Expanded(child: _buildCameraSection()),

          // Capture button
          _buildCaptureSection(),
        ],
      ),
    );
  }

  // ─── Step Indicator ──────────────────────────────────────

  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingLg,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingMd,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Step 1: QR ✅
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusFull,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.qr_code_rounded, size: 14, color: AppColors.success),
                  SizedBox(width: 4),
                  Text(
                    'QR ✅',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),

            // Arrow
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: AppColors.textMuted,
              ),
            ),

            // Step 2: Face 📷
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusFull,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.face_rounded, size: 14, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Face 📷',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // Attempt counter
            if (_attemptCount > 0)
              Text(
                '$_attemptCount / $_maxAttempts',
                style: TextStyle(
                  fontSize: 11,
                  color: _attemptCount >= _maxAttempts
                      ? AppColors.error
                      : AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── Camera Section ──────────────────────────────────────

  Widget _buildCameraSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingLg,
      ),
      child: Column(
        children: [
          // Camera preview with oval guide
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 3 / 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusXl,
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Camera preview
                      if (_isCameraReady && _cameraController != null)
                        CameraPreview(_cameraController!)
                      else
                        Container(
                          color: AppColors.surface,
                          child: const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                            ),
                          ),
                        ),

                      // Oval guide overlay
                      AnimatedBuilder(
                        animation: _pulseAnimation,
                        builder: (context, child) {
                          return CustomPaint(
                            painter: _OvalGuidePainter(
                              isDetected: _isFaceDetected,
                              pulseValue: _pulseAnimation.value,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Face status
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: _isFaceDetected
                  ? AppColors.success.withValues(alpha: 0.1)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusFull,
              ),
              border: Border.all(
                color: _isFaceDetected
                    ? AppColors.success.withValues(alpha: 0.3)
                    : AppColors.border,
              ),
            ),
            child: Text(
              _faceStatus,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _isFaceDetected
                    ? AppColors.success
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Capture Section ─────────────────────────────────────

  Widget _buildCaptureSection() {
    final bool maxReached = _attemptCount >= _maxAttempts;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.paddingLg,
        AppConstants.paddingMd,
        AppConstants.paddingLg,
        AppConstants.paddingXl,
      ),
      child: Column(
        children: [
          if (maxReached)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusMd,
                ),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                context.tr('noFaceDetected'),
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed:
                  (_isFaceDetected && !_isProcessing && !maxReached)
                      ? _captureAndVerify
                      : null,
              icon: const Icon(Icons.camera_alt_rounded, size: 20),
              label: Text(
                maxReached ? context.tr('error') : context.tr('takePhoto'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: AppColors.surface,
                disabledForegroundColor: AppColors.textMuted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMd,
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Processing Overlay ──────────────────────────────────

  Widget _buildProcessingOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(AppConstants.paddingXl),
          margin: const EdgeInsets.all(AppConstants.paddingLg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusXl),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: AppColors.primary),
              const SizedBox(height: 20),
              Text(
                _processingMessage,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // RESULT SCREEN
  // ═══════════════════════════════════════════════════════════

  Widget _buildResultScreen() {
    final result = _result!;
    final scorePercent = (result.score * 100).toStringAsFixed(1);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingLg),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // Animated icon
              AnimatedBuilder(
                animation: _resultScale,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _resultScale.value,
                    child: child,
                  );
                },
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: (result.success
                            ? AppColors.success
                            : AppColors.error)
                        .withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (result.success
                                ? AppColors.success
                                : AppColors.error)
                            .withValues(alpha: 0.15),
                        blurRadius: 32,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                  child: Icon(
                    result.success
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: result.success
                        ? AppColors.success
                        : AppColors.error,
                    size: 64,
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Title
              Text(
                result.success
                    ? context.tr('success')
                    : context.tr('error'),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                result.success
                    ? 'Attendance Confirmed!'
                    : 'Identity verification failed',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),

              const SizedBox(height: 24),

              // Score
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMd,
                  ),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.analytics_rounded,
                      size: 20,
                      color: result.success
                          ? AppColors.success
                          : AppColors.error,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Match: $scorePercent%',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: result.success
                            ? AppColors.success
                            : AppColors.error,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '(Min: 95%)',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),

              if (!result.success) ...[
                const SizedBox(height: 12),
                Text(
                  context.tr('noFaceDetected'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],

              const Spacer(flex: 3),

              // Actions
              if (result.success)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _navigateToHome,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.borderRadiusMd,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      context.tr('back'),
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                )
              else ...[
                if (_attemptCount < _maxAttempts)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _retryVerification,
                      icon: const Icon(Icons.refresh_rounded, size: 20),
                      label: Text(
                        context.tr('tryAgain'),
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppConstants.borderRadiusMd,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppConstants.paddingMd),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(
                        AppConstants.borderRadiusMd,
                      ),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      context.tr('noFaceDetected'),
                      style: TextStyle(
                        color: AppColors.error,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _navigateToHome,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: const BorderSide(color: AppColors.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.borderRadiusMd,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: Text(
                      context.tr('cancel'),
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Oval Guide Painter
// ═══════════════════════════════════════════════════════════════════════

class _OvalGuidePainter extends CustomPainter {
  final bool isDetected;
  final double pulseValue;

  _OvalGuidePainter({
    required this.isDetected,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final ovalWidth = size.width * 0.55 * pulseValue;
    final ovalHeight = size.height * 0.42 * pulseValue;

    final ovalRect = Rect.fromCenter(
      center: center,
      width: ovalWidth,
      height: ovalHeight,
    );

    // Dark overlay with oval cutout
    final overlayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.4);

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(ovalRect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, overlayPaint);

    // Oval border
    final borderPaint = Paint()
      ..color = isDetected
          ? AppColors.success.withValues(alpha: 0.8)
          : AppColors.error.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawOval(ovalRect, borderPaint);

    // Glow effect for detected face
    if (isDetected) {
      final glowPaint = Paint()
        ..color = AppColors.success.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

      canvas.drawOval(ovalRect, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _OvalGuidePainter oldDelegate) {
    return oldDelegate.isDetected != isDetected ||
        oldDelegate.pulseValue != pulseValue;
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Internal Models
// ═══════════════════════════════════════════════════════════════════════

class _VerificationResult {
  final bool success;
  final double score;

  const _VerificationResult({
    required this.success,
    required this.score,
  });
}

class _NoFaceException implements Exception {
  @override
  String toString() => 'No face detected in image';
}
