import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../utils/constants.dart';
import '../../utils/translation_helper.dart';
import '../../providers/session_provider.dart';
import '../../models/attendance_model.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Live Attendance Screen
/// Real-time list of students who have taken attendance in a session.
/// Shown as a bottom sheet from the QR Display screen.
/// ═══════════════════════════════════════════════════════════════════════

class LiveAttendanceScreen extends StatelessWidget {
  final String sessionId;
  final int totalStudents;

  const LiveAttendanceScreen({
    super.key,
    required this.sessionId,
    required this.totalStudents,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppConstants.borderRadiusXl),
        ),
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          _buildHeader(context),

          const Divider(color: AppColors.divider, height: 1),

          // Attendance list
          Expanded(child: _buildAttendanceList(context)),
        ],
      ),
    );
  }

  // ─── Header ──────────────────────────────────────────────

  Widget _buildHeader(BuildContext context) {
    return Consumer<SessionProvider>(
      builder: (context, provider, _) {
        final presentCount = provider.attendeeCount;
        final totalRecords = provider.liveAttendance.length;

        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppConstants.paddingLg,
            AppConstants.paddingMd,
            AppConstants.paddingLg,
            AppConstants.paddingMd,
          ),
          child: Row(
            children: [
              // Title + count
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('attendees'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.trf('recordsPresent', {
                        'records': '$totalRecords',
                        'present': '$presentCount',
                        'total': '$totalStudents',
                      }),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                    ),
                  ],
                ),
              ),

              // Live indicator
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusFull,
                  ),
                  border: Border.all(
                    color: AppColors.success.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PulsingDot(),
                    const SizedBox(width: 6),
                    const Text(
                      'LIVE',
                      style: TextStyle(
                        color: AppColors.success,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ─── Attendance List ─────────────────────────────────────

  Widget _buildAttendanceList(BuildContext context) {
    return Consumer<SessionProvider>(
      builder: (context, provider, _) {
        final records = provider.liveAttendance;

        if (records.isEmpty) {
          return _buildEmptyState(context);
        }

        // Sort: most recent first
        final sorted = List<AttendanceModel>.from(records)
          ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

        return ListView.builder(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.paddingMd,
            vertical: AppConstants.paddingSm,
          ),
          itemCount: sorted.length,
          itemBuilder: (context, index) {
            return _AttendanceEntryCard(
              record: sorted[index],
              index: index,
            );
          },
        );
      },
    );
  }

  // ─── Empty State ─────────────────────────────────────────

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.hourglass_empty_rounded,
              size: 32,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('waitingForStudents'),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            context.tr('studentsAppearHere'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Attendance Entry Card
// ═══════════════════════════════════════════════════════════════════════

class _AttendanceEntryCard extends StatefulWidget {
  final AttendanceModel record;
  final int index;

  const _AttendanceEntryCard({
    required this.record,
    required this.index,
  });

  @override
  State<_AttendanceEntryCard> createState() => _AttendanceEntryCardState();
}

class _AttendanceEntryCardState extends State<_AttendanceEntryCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _slideAnimation = Tween<double>(begin: 30, end: 0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    );

    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );

    // Stagger the animation based on index
    Future.delayed(Duration(milliseconds: widget.index * 60), () {
      if (mounted) _animController.forward();
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final record = widget.record;
    final timeStr = DateFormat('hh:mm a', 'ar').format(record.timestamp);

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: child,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(AppConstants.paddingMd),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
          border: Border.all(
            color: record.isPresent
                ? AppColors.success.withValues(alpha: 0.2)
                : record.isFailedFace
                    ? AppColors.error.withValues(alpha: 0.2)
                    : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            // Student avatar
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: record.isPresent
                    ? AppColors.success.withValues(alpha: 0.12)
                    : record.isFailedFace
                        ? AppColors.error.withValues(alpha: 0.12)
                        : AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusMd,
                ),
              ),
              child: Icon(
                record.isPresent
                    ? Icons.check_circle_rounded
                    : record.isFailedFace
                        ? Icons.cancel_rounded
                        : Icons.pending_rounded,
                color: record.isPresent
                    ? AppColors.success
                    : record.isFailedFace
                        ? AppColors.error
                        : AppColors.warning,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),

            // Student info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.studentName.isNotEmpty
                        ? record.studentName
                        : record.studentId,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    record.studentId,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                          fontSize: 11,
                        ),
                  ),
                ],
              ),
            ),

            // Verification badges
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _VerificationBadge(
                  label: 'QR',
                  isVerified: record.qrVerified,
                ),
                const SizedBox(width: 6),
                _VerificationBadge(
                  label: context.tr('face'),
                  isVerified: record.faceVerified,
                ),
              ],
            ),

            const SizedBox(width: 10),

            // Timestamp
            Text(
              timeStr,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Verification Badge
// ═══════════════════════════════════════════════════════════════════════

class _VerificationBadge extends StatelessWidget {
  final String label;
  final bool isVerified;

  const _VerificationBadge({
    required this.label,
    required this.isVerified,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: isVerified
            ? AppColors.success.withValues(alpha: 0.12)
            : AppColors.textMuted.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isVerified
              ? AppColors.success.withValues(alpha: 0.3)
              : AppColors.textMuted.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isVerified ? Icons.check_rounded : Icons.remove_rounded,
            size: 10,
            color: isVerified ? AppColors.success : AppColors.textMuted,
          ),
          const SizedBox(width: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: isVerified ? AppColors.success : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Pulsing Dot (Live Indicator)
// ═══════════════════════════════════════════════════════════════════════

class _PulsingDot extends StatefulWidget {
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.success
                .withValues(alpha: 0.5 + (_controller.value * 0.5)),
            boxShadow: [
              BoxShadow(
                color: AppColors.success
                    .withValues(alpha: 0.3 * _controller.value),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
        );
      },
    );
  }
}
