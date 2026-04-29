import 'dart:io';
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
import '../../widgets/custom_button.dart';
import '../../widgets/loading_overlay.dart';
import 'student_home_screen.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Face Registration Screen
/// Guided face capture flow for first-time student registration.
/// Uses front camera with live face detection feedback.
/// ═══════════════════════════════════════════════════════════════════════

class FaceRegistrationScreen extends StatefulWidget {
  const FaceRegistrationScreen({super.key});

  @override
  State<FaceRegistrationScreen> createState() => _FaceRegistrationScreenState();
}

class _FaceRegistrationScreenState extends State<FaceRegistrationScreen>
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

  // Multi-photo capture state
  final List<XFile> _capturedPhotos = [];
  final List<List<double>> _embeddings = [];
  final List<bool> _validationResults = [];
  bool _isValidating = false;
  bool _isSaving = false;
  int _phase = 0; // 0=instructions, 1=capture, 2=results

  // Processing state
  String _processingMessage = '';

  // Angle prompts
  static const List<String> _promptKeys = [
    'lookStraightPrompt', 'lookStraightPrompt', 'lookStraightPrompt',
    'turnLeftPrompt', 'turnRightPrompt',
    'lookUpPrompt', 'lookDownPrompt',
    'smilePrompt', 'neutralPrompt',
    'lookStraightPrompt', 'turnLeftPrompt', 'turnRightPrompt',
    'smilePrompt', 'lookStraightPrompt', 'neutralPrompt',
  ];

  String get _currentPrompt {
    final idx = _capturedPhotos.length % _promptKeys.length;
    return _promptKeys[idx];
  }

  int get _targetPhotos => AppConstants.targetRegistrationPhotos;

  // Animation
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Face detection throttle
  bool _isDetecting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _initializeServices();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pulseController.dispose();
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
    } else if (state == AppLifecycleState.resumed) {
      _initializeCamera();
    }
  }

  // ═══════════════════════════════════════════════════════════
  // INITIALIZATION
  // ═══════════════════════════════════════════════════════════

  Future<void> _initializeServices() async {
    try {
      // Initialize face recognition service
      await _faceService.initialize();

      // Initialize camera
      await _initializeCamera();

      if (mounted) {
        setState(() {
          _isInitializing = false;
          _faceStatus = context.tr('pointCameraToFace');
        });
      }
    } catch (e) {
      debugPrint('FaceRegistration: Init error - $e');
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

      // Find front camera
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

      // Lock to portrait
      await _cameraController!.lockCaptureOrientation(
        DeviceOrientation.portraitUp,
      );

      if (mounted) {
        setState(() => _isCameraReady = true);

        // Start face detection stream
        _startFaceDetection();
      }
    } catch (e) {
      debugPrint('FaceRegistration: Camera init error - $e');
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
      if (_isDetecting || _phase != 1 || _isProcessing) return;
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

      if (mounted && _phase == 1 && !_isProcessing) {
        setState(() {
          _isFaceDetected = result.isValid;
          _faceStatus = result.message;
        });
      }
    } catch (e) {
      // Silently ignore frame processing errors
    }
  }

  // ═══════════════════════════════════════════════════════════
  // PHASE TRANSITIONS
  // ═══════════════════════════════════════════════════════════

  void _startCapture() {
    setState(() => _phase = 1);
    _startFaceDetection();
  }

  // ═══════════════════════════════════════════════════════════
  // CAPTURE (Multi-Photo)
  // ═══════════════════════════════════════════════════════════

  Future<void> _captureImage() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _isProcessing) {
      return;
    }

    try {
      await _cameraController!.stopImageStream();
      setState(() => _isProcessing = true);

      final XFile image = await _cameraController!.takePicture();

      setState(() {
        _capturedPhotos.add(image);
        _isProcessing = false;
        _isFaceDetected = false;
      });

      HapticFeedback.lightImpact();

      // Check if we have enough photos
      if (_capturedPhotos.length >= _targetPhotos) {
        // Move to validation phase
        await _validateAndProcess();
      } else {
        // Continue capturing
        _startFaceDetection();
      }
    } catch (e) {
      debugPrint('FaceRegistration: Capture error - $e');
      setState(() {
        _isProcessing = false;
        _faceStatus = context.tr('noFaceDetected');
      });
      _startFaceDetection();
    }
  }

  // ═══════════════════════════════════════════════════════════
  // VALIDATION (Batch)
  // ═══════════════════════════════════════════════════════════

  Future<void> _validateAndProcess() async {
    setState(() {
      _isValidating = true;
      _phase = 2;
      _processingMessage = context.tr('validatingPhotos');
    });

    try {
      _embeddings.clear();
      _validationResults.clear();

      // Generate embeddings for each photo
      for (int i = 0; i < _capturedPhotos.length; i++) {
        _updateProcessing(
          '${context.tr('processingFace')} (${i + 1}/${_capturedPhotos.length})',
        );

        try {
          final imgFile = await _faceService.loadImageFromFile(
            _capturedPhotos[i].path,
          );
          if (imgFile == null) {
            _embeddings.add([]);
            _validationResults.add(false);
            continue;
          }

          final inputImage = _faceService.convertXFileToInputImage(
            _capturedPhotos[i].path,
          );
          final face = await _faceService.detectFace(inputImage);
          if (face == null) {
            _embeddings.add([]);
            _validationResults.add(false);
            continue;
          }

          final croppedFace = _faceService.cropFace(imgFile, face);
          final embedding = await _faceService.generateEmbedding(croppedFace);
          _embeddings.add(embedding);
          _validationResults.add(true); // Tentatively valid
        } catch (e) {
          debugPrint('FaceRegistration: Photo $i failed - $e');
          _embeddings.add([]);
          _validationResults.add(false);
        }
      }

      // Cross-validate: compare all valid embeddings against the anchor
      final validEmbeddings = <List<double>>[];
      for (int i = 0; i < _embeddings.length; i++) {
        if (_validationResults[i] && _embeddings[i].isNotEmpty) {
          validEmbeddings.add(_embeddings[i]);
        }
      }

      if (validEmbeddings.isNotEmpty) {
        final batchResults = _faceService.validateBatchSamePerson(
          validEmbeddings,
          threshold: AppConstants.registrationSimilarityThreshold,
        );

        // Map batch results back to full array
        int validIdx = 0;
        for (int i = 0; i < _validationResults.length; i++) {
          if (_validationResults[i] && _embeddings[i].isNotEmpty) {
            _validationResults[i] = batchResults[validIdx];
            validIdx++;
          }
        }
      }

      setState(() => _isValidating = false);
    } catch (e) {
      debugPrint('FaceRegistration: Validation error - $e');
      setState(() => _isValidating = false);
      _showError(e.toString());
    }
  }

  int get _acceptedCount =>
      _validationResults.where((r) => r).length;

  bool get _hasEnoughPhotos =>
      _acceptedCount >= AppConstants.minRegistrationPhotos;

  // ═══════════════════════════════════════════════════════════
  // SAVE ALL EMBEDDINGS
  // ═══════════════════════════════════════════════════════════

  Future<void> _saveAllEmbeddings() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final uid = authProvider.currentUser?.uid ?? '';

    setState(() {
      _isSaving = true;
      _processingMessage = context.tr('savingFaceData');
    });

    try {
      final acceptedEmbeddings = <List<double>>[];
      final imageUrls = <String>[];

      int uploadIdx = 0;
      for (int i = 0; i < _capturedPhotos.length; i++) {
        if (!_validationResults[i] || _embeddings[i].isEmpty) continue;

        _updateProcessing(
          '${context.tr('uploadingPhoto')} (${uploadIdx + 1}/$_acceptedCount)',
        );

        final imageBytes = await _capturedPhotos[i].readAsBytes();
        final url = await _storageService.uploadFaceImage(
          uid, imageBytes, uploadIdx,
        );

        acceptedEmbeddings.add(_embeddings[i]);
        imageUrls.add(url);
        uploadIdx++;
      }

      _updateProcessing(context.tr('savingFaceData'));
      await _firestoreService.updateFaceData(uid, acceptedEmbeddings, imageUrls);

      await authProvider.refreshUser();

      if (mounted) {
        setState(() => _isSaving = false);
        _showSuccessAndNavigate();
      }
    } catch (e) {
      debugPrint('FaceRegistration: Save error - $e');
      if (mounted) {
        setState(() => _isSaving = false);
        _showError(e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  void _updateProcessing(String message) {
    if (mounted) {
      setState(() => _processingMessage = message);
    }
  }

  void _showSuccessAndNavigate() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLg),
          side: const BorderSide(color: AppColors.border),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 48,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              context.tr('faceRegistered'),
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('requiredForAttendance'),
              style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(
                    builder: (_) => const StudentHomeScreen(),
                  ),
                  (route) => false,
                );
              },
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
                context.tr('continue_'),
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.error),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: AppColors.textPrimary),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.card,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
          side: const BorderSide(color: AppColors.error, width: 1),
        ),
        margin: const EdgeInsets.all(AppConstants.paddingMd),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return LoadingOverlay(
      isLoading: _isSaving,
      message: _processingMessage,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            onPressed: () => Navigator.of(context).pop(),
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
            ? _buildInitializing()
            : _initError != null
                ? _buildError()
                : _phase == 0
                    ? _buildInstructionsPhase()
                    : _phase == 1
                        ? _buildCapturePhase()
                        : _buildResultsPhase(),
      ),
    );
  }

  // ─── Loading State ───────────────────────────────────────

  Widget _buildInitializing() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: AppColors.primary),
          const SizedBox(height: 24),
          Text(
            context.tr('initializingCamera'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
        ],
      ),
    );
  }

  // ─── Error State ─────────────────────────────────────────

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
                Icons.camera_alt_outlined,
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
            CustomButton(
              text: context.tr('tryAgain'),
              icon: Icons.refresh_rounded,
              onPressed: () {
                setState(() {
                  _isInitializing = true;
                  _initError = null;
                });
                _initializeServices();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── Phase 0: Instructions ──────────────────────────────

  Widget _buildInstructionsPhase() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingLg),
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: 100, height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.face_rounded, size: 56, color: AppColors.primary),
            ),
            const SizedBox(height: 24),
            Text(
              context.tr('faceRegistration'),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              context.trf('multiPhotoSubtitle', {'count': '$_targetPhotos'}),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _instructionRow(context.tr('goodLighting'), Icons.wb_sunny_rounded),
                  _instructionRow(context.tr('lookStraight'), Icons.visibility_rounded),
                  _instructionRow(context.tr('noAccessories'), Icons.no_accounts_rounded),
                  _instructionRow(context.trf('multiPhotoSubtitle', {'count': '$_targetPhotos'}), Icons.burst_mode_rounded),
                ],
              ),
            ),
            const Spacer(),
            CustomButton(
              text: context.tr('startCapture'),
              icon: Icons.camera_alt_rounded,
              onPressed: _startCapture,
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _instructionRow(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.success),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }

  // ─── Phase 1: Guided Capture ────────────────────────────

  Widget _buildCapturePhase() {
    return Column(
      children: [
        // Progress bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppConstants.paddingLg, vertical: 8),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    context.trf('photoProgress', {
                      'current': '${_capturedPhotos.length}',
                      'total': '$_targetPhotos',
                    }),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    context.tr(_currentPrompt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.primary, fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: _capturedPhotos.length / _targetPhotos,
                  backgroundColor: AppColors.surface,
                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),

        // Camera preview
        Expanded(child: _buildCameraPreview()),

        // Capture controls
        _buildCaptureControls(),
      ],
    );
  }

  Widget _buildCameraPreview() {
    if (!_isCameraReady || _cameraController == null) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppConstants.paddingLg),
        child: AspectRatio(
          aspectRatio: 3 / 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppConstants.borderRadiusXl),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.diagonal3Values(-1.0, 1.0, 1.0),
                  child: CameraPreview(_cameraController!),
                ),
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return CustomPaint(
                      painter: _FaceGuideOverlayPainter(
                        isFaceDetected: _isFaceDetected,
                        pulseValue: _pulseAnimation.value,
                      ),
                    );
                  },
                ),
                Positioned(
                  bottom: 16, left: 16, right: 16,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(AppConstants.borderRadiusFull),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _isFaceDetected ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                          color: _isFaceDetected ? AppColors.success : AppColors.warning,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _faceStatus,
                            style: TextStyle(
                              color: _isFaceDetected ? AppColors.success : AppColors.textSecondary,
                              fontSize: 13, fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1, overflow: TextOverflow.ellipsis,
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
    );
  }

  Widget _buildCaptureControls() {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.paddingLg, AppConstants.paddingMd,
        AppConstants.paddingLg, AppConstants.paddingXl,
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: (_isFaceDetected && !_isProcessing) ? _captureImage : null,
            child: AnimatedContainer(
              duration: AppConstants.animNormal,
              width: 72, height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: _isFaceDetected ? AppColors.primary : AppColors.textMuted,
                  width: 4,
                ),
              ),
              child: Center(
                child: AnimatedContainer(
                  duration: AppConstants.animNormal,
                  width: 56, height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _isFaceDetected ? AppColors.primary : AppColors.textMuted.withValues(alpha: 0.3),
                  ),
                  child: _isProcessing
                      ? const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : Icon(
                          Icons.camera_alt_rounded,
                          color: _isFaceDetected ? Colors.white : AppColors.textMuted,
                          size: 24,
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _isFaceDetected ? context.tr('takePhoto') : context.tr('pointCameraToFace'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  // ─── Phase 2: Results ───────────────────────────────────

  Widget _buildResultsPhase() {
    if (_isValidating) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: AppColors.primary),
            const SizedBox(height: 24),
            Text(_processingMessage, style: TextStyle(color: AppColors.textMuted)),
          ],
        ),
      );
    }

    final rejected = _validationResults.where((r) => !r).length;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.paddingLg),
        child: Column(
          children: [
            // Summary
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
                border: Border.all(color: _hasEnoughPhotos ? AppColors.success : AppColors.error),
              ),
              child: Row(
                children: [
                  Icon(
                    _hasEnoughPhotos ? Icons.check_circle_rounded : Icons.warning_rounded,
                    color: _hasEnoughPhotos ? AppColors.success : AppColors.error,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.trf('photosAccepted', {'count': '$_acceptedCount'}),
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.success,
                          ),
                        ),
                        if (rejected > 0)
                          Text(
                            context.trf('photosRejected', {'count': '$rejected'}),
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.error),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Photo grid
            Expanded(
              child: GridView.builder(
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8,
                ),
                itemCount: _capturedPhotos.length,
                itemBuilder: (context, index) {
                  final isAccepted = index < _validationResults.length && _validationResults[index];
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(AppConstants.borderRadiusSm),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.file(File(_capturedPhotos[index].path), fit: BoxFit.cover),
                        Positioned(
                          top: 4, right: 4,
                          child: Container(
                            width: 24, height: 24,
                            decoration: BoxDecoration(
                              color: isAccepted ? AppColors.success : AppColors.error,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isAccepted ? Icons.check_rounded : Icons.close_rounded,
                              color: Colors.white, size: 16,
                            ),
                          ),
                        ),
                        if (!isAccepted)
                          Container(color: Colors.black.withValues(alpha: 0.4)),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Action buttons
            if (!_hasEnoughPhotos)
              Text(
                context.trf('notEnoughPhotos', {'min': '${AppConstants.minRegistrationPhotos}'}),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.error),
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 12),
            if (_hasEnoughPhotos)
              CustomButton(
                text: context.tr('completeRegistration'),
                icon: Icons.check_circle_rounded,
                onPressed: _saveAllEmbeddings,
              )
            else
              CustomButton(
                text: context.tr('retakeRejected'),
                icon: Icons.refresh_rounded,
                onPressed: () {
                  // Reset and go back to capture
                  _capturedPhotos.clear();
                  _embeddings.clear();
                  _validationResults.clear();
                  setState(() {
                    _phase = 1;
                    _isFaceDetected = false;
                  });
                  _startFaceDetection();
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Face Guide Overlay Painter
// Draws an oval guide with pulsing animation and detection feedback.
// ═══════════════════════════════════════════════════════════════════════

class _FaceGuideOverlayPainter extends CustomPainter {
  final bool isFaceDetected;
  final double pulseValue;

  _FaceGuideOverlayPainter({
    required this.isFaceDetected,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final ovalWidth = size.width * 0.55 * pulseValue;
    final ovalHeight = size.height * 0.4 * pulseValue;

    final ovalRect = Rect.fromCenter(
      center: center,
      width: ovalWidth,
      height: ovalHeight,
    );

    // Draw semi-transparent overlay outside the oval
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(ovalRect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.4),
    );

    // Draw oval border
    final borderColor = isFaceDetected
        ? const Color(0xFF22C55E) // success green
        : const Color(0xFFF97316); // warning orange

    canvas.drawOval(
      ovalRect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    // Draw glow effect when detected
    if (isFaceDetected) {
      canvas.drawOval(
        ovalRect.inflate(4),
        Paint()
          ..color = borderColor.withValues(alpha: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    // Draw corner markers
    _drawCornerMarkers(canvas, ovalRect, borderColor);
  }

  void _drawCornerMarkers(Canvas canvas, Rect rect, Color color) {
    final markerLength = rect.width * 0.1;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    // Top center
    final topCenter = Offset(rect.center.dx, rect.top);
    canvas.drawLine(
      topCenter + Offset(-markerLength / 2, 0),
      topCenter + Offset(markerLength / 2, 0),
      paint,
    );

    // Bottom center
    final bottomCenter = Offset(rect.center.dx, rect.bottom);
    canvas.drawLine(
      bottomCenter + Offset(-markerLength / 2, 0),
      bottomCenter + Offset(markerLength / 2, 0),
      paint,
    );

    // Left center
    final leftCenter = Offset(rect.left, rect.center.dy);
    canvas.drawLine(
      leftCenter + Offset(0, -markerLength / 2),
      leftCenter + Offset(0, markerLength / 2),
      paint,
    );

    // Right center
    final rightCenter = Offset(rect.right, rect.center.dy);
    canvas.drawLine(
      rightCenter + Offset(0, -markerLength / 2),
      rightCenter + Offset(0, markerLength / 2),
      paint,
    );
  }

  @override
  bool shouldRepaint(_FaceGuideOverlayPainter oldDelegate) {
    return oldDelegate.isFaceDetected != isFaceDetected ||
        oldDelegate.pulseValue != pulseValue;
  }
}
