import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../utils/constants.dart';
import '../../utils/translation_helper.dart';
import '../../models/course_model.dart';
import '../../models/attendance_model.dart';
import '../../models/session_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Student Attendance History
/// Shows attendance records for a specific course with animated stats.
/// ═══════════════════════════════════════════════════════════════════════

class StudentAttendanceHistory extends StatefulWidget {
  final CourseModel course;

  const StudentAttendanceHistory({
    super.key,
    required this.course,
  });

  @override
  State<StudentAttendanceHistory> createState() =>
      _StudentAttendanceHistoryState();
}

class _StudentAttendanceHistoryState extends State<StudentAttendanceHistory>
    with SingleTickerProviderStateMixin {
  final FirestoreService _firestoreService = FirestoreService();

  List<AttendanceModel> _records = [];
  List<SessionModel> _sessions = [];
  bool _isLoading = true;

  late AnimationController _progressController;
  late Animation<double> _progressAnimation;

  int get _totalSessions => _sessions.length;
  int get _presentCount =>
      _records.where((r) => r.status == 'present').length;
  int get _absentCount => _totalSessions - _presentCount;
  double get _percentage =>
      _totalSessions > 0 ? (_presentCount / _totalSessions) : 0.0;

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _progressAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _progressController,
        curve: Curves.easeOutCubic,
      ),
    );
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final uid = authProvider.currentUser?.uid ?? '';

      // Load sessions for the course
      _sessions = await _firestoreService.getCourseSessions(
        widget.course.courseId,
      );

      // Load student's attendance records
      _records = await _firestoreService.getStudentCourseAttendance(
        uid,
        widget.course.courseId,
      );
    } catch (e) {
      debugPrint('AttendanceHistory: Load error - $e');
    }

    if (mounted) {
      setState(() => _isLoading = false);
      _progressController.forward();
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              Icons.arrow_back_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
        ),
        title: Text(context.tr('attendanceHistory')),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              color: AppColors.primary,
              backgroundColor: AppColors.surface,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppConstants.paddingMd,
                ),
                children: [
                  const SizedBox(height: 8),

                  // ─── Course Info Header ────────────
                  _buildCourseHeader(context),
                  const SizedBox(height: 20),

                  // ─── Stats Card with Progress ──────
                  _buildStatsCard(context),
                  const SizedBox(height: 24),

                  // ─── Session Records ───────────────
                  Text(
                    context.tr('sessionDetails'),
                    style:
                        Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                  ),
                  const SizedBox(height: 12),

                  if (_sessions.isEmpty)
                    _buildEmptyRecords(context)
                  else
                    ..._buildSessionList(context),

                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  // ─── Course Header ───────────────────────────────────

  Widget _buildCourseHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0.12),
            AppColors.secondary.withValues(alpha: 0.06),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLg),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMd,
              ),
            ),
            child: Center(
              child: Text(
                widget.course.courseCode.isNotEmpty
                    ? widget.course.courseCode.substring(
                        0,
                        widget.course.courseCode.length > 2
                            ? 2
                            : widget.course.courseCode.length,
                      )
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.course.courseName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.course.courseCode} • ${widget.course.doctorName}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── Stats Card ──────────────────────────────────────

  Widget _buildStatsCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingLg),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLg),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circular Progress
          AnimatedBuilder(
            animation: _progressAnimation,
            builder: (context, child) {
              return SizedBox(
                width: 100,
                height: 100,
                child: CustomPaint(
                  painter: _CircularProgressPainter(
                    progress: _percentage * _progressAnimation.value,
                    strokeWidth: 8,
                    backgroundColor:
                        AppColors.primary.withValues(alpha: 0.12),
                    progressColor: _getProgressColor(),
                  ),
                  child: Center(
                    child: Text(
                      '${(_percentage * 100 * _progressAnimation.value).toStringAsFixed(0)}%',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: _getProgressColor(),
                          ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 24),

          // Stats
          Expanded(
            child: Column(
              children: [
                _StatRow(
                  label: context.tr('totalSessions'),
                  value: '$_totalSessions',
                  color: AppColors.textPrimary,
                  icon: Icons.calendar_today_rounded,
                ),
                const SizedBox(height: 12),
                _StatRow(
                  label: context.tr('present'),
                  value: '$_presentCount',
                  color: AppColors.success,
                  icon: Icons.check_circle_rounded,
                ),
                const SizedBox(height: 12),
                _StatRow(
                  label: context.tr('absent'),
                  value: '$_absentCount',
                  color: AppColors.error,
                  icon: Icons.cancel_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getProgressColor() {
    if (_percentage >= 0.75) return AppColors.success;
    if (_percentage >= 0.50) return AppColors.warning;
    return AppColors.error;
  }

  // ─── Session List ────────────────────────────────────

  List<Widget> _buildSessionList(BuildContext context) {
    return _sessions.map((session) {
      // Find matching attendance record
      final record = _records.where(
        (r) => r.sessionId == session.sessionId,
      );
      final hasRecord = record.isNotEmpty;
      final isPresent = hasRecord && record.first.status == 'present';
      final confidence = hasRecord ? record.first.confidenceScore : 0.0;

      final dateStr =
          DateFormat('yyyy/MM/dd').format(session.startTime);
      final timeStr = DateFormat('HH:mm').format(session.startTime);

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Container(
          padding: const EdgeInsets.all(AppConstants.paddingMd),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(
              AppConstants.borderRadiusMd,
            ),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              // Status icon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isPresent
                      ? AppColors.success.withValues(alpha: 0.1)
                      : AppColors.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMd,
                  ),
                ),
                child: Icon(
                  isPresent
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  color: isPresent ? AppColors.success : AppColors.error,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),

              // Session info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          dateStr,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          timeStr,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isPresent ? context.tr('present') : context.tr('absent'),
                      style:
                          Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: isPresent
                                    ? AppColors.success
                                    : AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                    ),
                  ],
                ),
              ),

              // Confidence score (if present)
              if (isPresent && confidence > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(
                      AppConstants.borderRadiusFull,
                    ),
                  ),
                  child: Text(
                    '${(confidence * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }).toList();
  }

  // ─── Empty Records ───────────────────────────────────

  Widget _buildEmptyRecords(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 40),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.history_rounded,
                size: 36,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('noSessionsRecorded'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('attendanceWillAppear'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Supporting Widgets
// ═══════════════════════════════════════════════════════════════════════

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;

  const _StatRow({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        const Spacer(),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}

/// ═══════════════════════════════════════════════════════════════════════
/// Circular Progress Painter
/// Custom painter for the animated attendance percentage ring.
/// ═══════════════════════════════════════════════════════════════════════

class _CircularProgressPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color backgroundColor;
  final Color progressColor;

  _CircularProgressPainter({
    required this.progress,
    required this.strokeWidth,
    required this.backgroundColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2, // Start from top
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_CircularProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.progressColor != progressColor;
  }
}
