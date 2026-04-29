import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../utils/constants.dart';
import '../../utils/translation_helper.dart';
import '../../providers/session_provider.dart';
import '../../screens/doctor/live_attendance_screen.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// QR Display Screen — 2026 Premium Design
/// Navy-blue themed QR display with large centered code, countdown ring,
/// and clean professional layout using the updated color palette.
/// ═══════════════════════════════════════════════════════════════════════

class QrDisplayScreen extends StatefulWidget {
  final String courseId;
  final String courseName;
  final String courseCode;
  final String doctorId;
  final int totalStudents;

  const QrDisplayScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.doctorId,
    required this.totalStudents,
  });

  @override
  State<QrDisplayScreen> createState() => _QrDisplayScreenState();
}

class _QrDisplayScreenState extends State<QrDisplayScreen>
    with TickerProviderStateMixin {
  // UI state
  bool _isStarting = true;
  String? _startError;

  // Animations
  late AnimationController _countdownController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Countdown ring (5s loop)
    _countdownController = AnimationController(
      vsync: this,
      duration: Duration(
        seconds: AppConstants.qrRefreshIntervalSeconds,
      ),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _countdownController.forward(from: 0);
        }
      });

    // Pulse glow
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2500),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    WakelockPlus.enable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _startSession();
  }

  Future<void> _startSession() async {
    try {
      final provider = Provider.of<SessionProvider>(context, listen: false);
      await provider.startSession(
        courseId: widget.courseId,
        courseName: widget.courseName,
        doctorId: widget.doctorId,
      );
      if (mounted) {
        setState(() => _isStarting = false);
        _countdownController.forward();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isStarting = false;
          _startError = e.toString();
        });
      }
    }
  }

  Future<void> _endSession() async {
    try {
      final provider = Provider.of<SessionProvider>(context, listen: false);
      await provider.endSession();
    } catch (e) {
      debugPrint('QrDisplay: End session error - $e');
    }

    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    if (mounted) Navigator.of(context).pop();
  }

  void _openLiveAttendance() {
    final provider = Provider.of<SessionProvider>(context, listen: false);

    if (provider.activeSession == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChangeNotifierProvider.value(
          value: provider,
          child: LiveAttendanceScreen(
            sessionId: provider.activeSession!.sessionId,
            totalStudents: widget.totalStudents,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _countdownController.dispose();
    _pulseController.dispose();
    WakelockPlus.disable();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    if (_isStarting) return _buildLoading();
    if (_startError != null) return _buildError();
    return _buildQrScreen();
  }

  Widget _buildLoading() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            ),
            const SizedBox(height: 24),
            Text(
              context.tr('startingSession'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.error,
                  size: 36,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                context.tr('sessionStartFailed'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                _startError ?? '',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.tr('back')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Main QR Screen ─────────────────────────────────────

  Widget _buildQrScreen() {
    return Scaffold(
      backgroundColor: const Color(0xFF1E3A5F), // Navy blue background
      body: Consumer<SessionProvider>(
        builder: (context, provider, _) {
          final qrData = provider.currentQrData;

          return SafeArea(
            child: Column(
              children: [
                // Top bar
                _buildTopBar(),

                const SizedBox(height: 12),

                // Course info
                Text(
                  widget.courseName,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFACC15).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(
                      AppConstants.borderRadiusFull,
                    ),
                  ),
                  child: Text(
                    widget.courseCode,
                    style: const TextStyle(
                      color: Color(0xFFFACC15),
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),

                const Spacer(flex: 2),

                // QR with countdown ring and glow
                _buildQrWithRing(qrData),

                const Spacer(flex: 1),

                // Live attendee counter
                _buildAttendeeCounter(provider),

                const Spacer(flex: 2),

                // Bottom actions
                _buildBottomActions(),
              ],
            ),
          );
        },
      ),
    );
  }

  // ─── Top Bar ─────────────────────────────────────────────

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      child: Row(
        children: [
          GestureDetector(
            onTap: _endSession,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusMd,
                ),
              ),
              child: const Icon(
                Icons.close_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const Spacer(),

          // Live indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppConstants.borderRadiusFull),
              border: Border.all(
                color: const Color(0xFFDC2626).withValues(alpha: 0.4),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDC2626),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
                const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),

          const Spacer(),
          const SizedBox(width: 44), // Balance
        ],
      ),
    );
  }

  // ─── QR with Countdown Ring ──────────────────────────────

  Widget _buildQrWithRing(String? qrData) {
    // Make QR bigger — use 75% of screen width
    final qrSize = MediaQuery.of(context).size.width * 0.75;

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFACC15).withValues(
                  alpha: 0.12 * _pulseAnimation.value,
                ),
                blurRadius: 60,
                spreadRadius: 20,
              ),
            ],
          ),
          child: child,
        );
      },
      child: SizedBox(
        width: qrSize + 40,
        height: qrSize + 40,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Countdown ring
            SizedBox(
              width: qrSize + 32,
              height: qrSize + 32,
              child: AnimatedBuilder(
                animation: _countdownController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _CountdownRingPainter(
                      progress: _countdownController.value,
                    ),
                  );
                },
              ),
            ),

            // QR code — large, white, with generous padding
            Container(
              width: qrSize,
              height: qrSize,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusXl,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 30,
                    spreadRadius: 2,
                  ),
                ],
              ),
              padding: const EdgeInsets.all(24),
              child: qrData != null && qrData.isNotEmpty
                  ? QrImageView(
                      data: qrData,
                      version: QrVersions.auto,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Color(0xFF1E3A5F), // Navy QR eyes
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Color(0xFF111827), // Dark modules for contrast
                      ),
                    )
                  : Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        backgroundColor:
                            AppColors.primary.withValues(alpha: 0.1),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Attendee Counter ────────────────────────────────────

  Widget _buildAttendeeCounter(SessionProvider provider) {
    final count = provider.attendeeCount;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusXl),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: const TextStyle(
              fontSize: 56,
              fontWeight: FontWeight.w900,
              color: Color(0xFFFACC15), // Yellow accent number
              height: 1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.trf('studentsPresentOf', {
              'count': '$count',
              'total': '${widget.totalStudents}',
            }),
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Bottom Actions ──────────────────────────────────────

  Widget _buildBottomActions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.paddingLg,
        0,
        AppConstants.paddingLg,
        AppConstants.paddingLg,
      ),
      child: Row(
        children: [
          // View attendance
          Expanded(
            child: GestureDetector(
              onTap: _openLiveAttendance,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusLg,
                  ),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.people_rounded,
                        size: 18,
                        color: Colors.white.withValues(alpha: 0.8),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.tr('attendance'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // End session
          Expanded(
            child: GestureDetector(
              onTap: _endSession,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFACC15), Color(0xFFF59E0B)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusLg,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFFACC15).withValues(alpha: 0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.stop_circle_rounded,
                        size: 18,
                        color: Color(0xFF1E3A5F),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        context.tr('endSession'),
                        style: const TextStyle(
                          color: Color(0xFF1E3A5F),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Countdown Ring Painter — uses yellow accent + brown track
// ═══════════════════════════════════════════════════════════════════════

class _CountdownRingPainter extends CustomPainter {
  final double progress;

  _CountdownRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Track — subtle white ring
    final trackPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawCircle(center, radius, trackPaint);

    // Progress arc — yellow to brown gradient
    final progressPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFACC15), Color(0xFF8B5E3C)],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * pi * (1 - progress);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );

    // Dot at end — yellow
    final dotAngle = -pi / 2 + sweepAngle;
    final dotCenter = Offset(
      center.dx + radius * cos(dotAngle),
      center.dy + radius * sin(dotAngle),
    );

    final dotPaint = Paint()
      ..color = const Color(0xFFFACC15)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(dotCenter, 5, dotPaint);

    // Dot glow
    final glowPaint = Paint()
      ..color = const Color(0xFFFACC15).withValues(alpha: 0.4)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawCircle(dotCenter, 8, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _CountdownRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
