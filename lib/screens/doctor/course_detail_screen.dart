import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../utils/constants.dart';
import '../../utils/translation_helper.dart';
import '../../models/course_model.dart';
import '../../models/session_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/course_provider.dart';
import '../../services/firestore_service.dart';
import 'import_csv_screen.dart';
import 'qr_display_screen.dart';
import 'export_report_screen.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Course Detail Screen
/// Shows course info with Students and Sessions tabs.
/// ═══════════════════════════════════════════════════════════════════════

class CourseDetailScreen extends StatefulWidget {
  final CourseModel course;

  const CourseDetailScreen({
    super.key,
    required this.course,
  });

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final FirestoreService _firestoreService = FirestoreService();

  List<SessionModel> _sessions = [];
  bool _isLoadingSessions = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() => _isLoadingSessions = true);
    try {
      _sessions = await _firestoreService.getCourseSessions(
        widget.course.courseId,
      );
    } catch (e) {
      debugPrint('CourseDetail: Load sessions error - $e');
    }
    if (mounted) {
      setState(() => _isLoadingSessions = false);
    }
  }

  void _startSession(CourseModel course) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final doctorId = authProvider.currentUser?.uid ?? '';

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => QrDisplayScreen(
          courseId: course.courseId,
          courseName: course.courseName,
          courseCode: course.courseCode,
          doctorId: doctorId,
          totalStudents: course.studentCount,
        ),
      ),
    ).then((_) {
      // Refresh sessions when returning from QR display
      _loadSessions();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showRemoveStudentDialog(String studentId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLg),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text(context.tr('removeStudent')),
        content: Text(context.trf('removeStudentConfirm', {'id': studentId})),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              final courseProvider =
                  Provider.of<CourseProvider>(this.context, listen: false);
              await courseProvider.removeStudentFromCourse(
                widget.course.courseId,
                studentId,
              );
            },
            child: Text(
              context.tr('remove'),
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CourseProvider>(
      builder: (context, courseProvider, _) {
        final course =
            courseProvider.getCourseById(widget.course.courseId) ??
                widget.course;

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
            title: Text(course.courseName),
            actions: [
              PopupMenuButton<String>(
                icon: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(
                      AppConstants.borderRadiusSm,
                    ),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.more_vert_rounded,
                    color: AppColors.textSecondary,
                    size: 18,
                  ),
                ),
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMd,
                  ),
                  side: const BorderSide(color: AppColors.border),
                ),
                onSelected: (value) {
                  if (value == 'export') {
                    _showExportFeedback();
                  } else if (value == 'delete') {
                    _showDeleteDialog(course);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'export',
                    child: Row(
                      children: [
                        const Icon(Icons.download_rounded,
                            color: AppColors.textSecondary, size: 20),
                        const SizedBox(width: 12),
                        Text(context.tr('exportReport')),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(Icons.delete_outline_rounded,
                            color: AppColors.error, size: 20),
                        const SizedBox(width: 12),
                        Text(context.tr('deleteCourse'),
                            style: const TextStyle(color: AppColors.error)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: Column(
            children: [
              // Course info header
              _buildCourseHeader(context, course),
              const SizedBox(height: 8),

              // Tab bar
              _buildTabBar(context, course),

              // Tab views
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildStudentsTab(context, course),
                    _buildSessionsTab(context),
                  ],
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _startSession(course),
            backgroundColor: AppColors.success,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.qr_code_rounded),
            label: Text(
              context.tr('startSession'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        );
      },
    );
  }

  // ─── Course Header ───────────────────────────────────────

  Widget _buildCourseHeader(BuildContext context, CourseModel course) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMd,
      ),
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
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMd,
              ),
            ),
            child: Center(
              child: Text(
                course.courseCode.isNotEmpty
                    ? course.courseCode.substring(
                        0,
                        course.courseCode.length > 2
                            ? 2
                            : course.courseCode.length,
                      )
                    : '?',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  course.courseCode,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                if (course.description != null &&
                    course.description!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    course.description!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          // Stats
          Column(
            children: [
              _StatBadge(
                icon: Icons.people_outline_rounded,
                value: '${course.studentCount}',
                label: context.tr('studentLabel'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Tab Bar ─────────────────────────────────────────────

  Widget _buildTabBar(BuildContext context, CourseModel course) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMd,
        vertical: AppConstants.paddingSm,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFACC15), Color(0xFFF59E0B)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(
            AppConstants.borderRadiusSm,
          ),
        ),
        labelColor: AppColors.textPrimary,
        unselectedLabelColor: AppColors.textMuted,
        dividerColor: Colors.transparent,
        padding: const EdgeInsets.all(4),
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
        tabs: [
          Tab(text: '${context.tr('students')} (${course.studentCount})'),
          Tab(text: '${context.tr('sessions')} (${_sessions.length})'),
        ],
      ),
    );
  }

  // ─── Students Tab ────────────────────────────────────────

  Widget _buildStudentsTab(BuildContext context, CourseModel course) {
    if (course.studentIds.isEmpty) {
      return _buildEmptyStudents(context);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.paddingMd,
        AppConstants.paddingSm,
        AppConstants.paddingMd,
        100,
      ),
      itemCount: course.studentIds.length + 1, // +1 for import button
      itemBuilder: (context, index) {
        if (index == 0) {
          return _buildImportButton(context);
        }

        final studentId = course.studentIds[index - 1];
        return _StudentTile(
          studentId: studentId,
          index: index,
          onRemove: () => _showRemoveStudentDialog(studentId),
        );
      },
    );
  }

  Widget _buildEmptyStudents(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.people_outline_rounded,
              size: 40,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            context.tr('noStudentsEnrolled'),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('importFromCsv'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
          const SizedBox(height: 24),
          _buildImportButton(context),
        ],
      ),
    );
  }

  Widget _buildImportButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () async {
            final result = await Navigator.of(context).push<bool>(
              MaterialPageRoute(
                builder: (_) => ImportCsvScreen(
                  courseId: widget.course.courseId,
                  courseName: widget.course.courseName,
                ),
              ),
            );
            if (result == true) {
              _loadSessions(); // Refresh
            }
          },
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
          child: Container(
            padding: const EdgeInsets.all(AppConstants.paddingMd),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMd,
              ),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.3),
                style: BorderStyle.solid,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.file_upload_outlined,
                  color: AppColors.secondary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  context.tr('importCsvButton'),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── Sessions Tab ────────────────────────────────────────

  Widget _buildSessionsTab(BuildContext context) {
    if (_isLoadingSessions) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_sessions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_today_rounded,
                size: 40,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              context.tr('noSessionsYet'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              context.tr('startNewSession'),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.paddingMd,
        AppConstants.paddingSm,
        AppConstants.paddingMd,
        100,
      ),
      itemCount: _sessions.length,
      itemBuilder: (context, index) {
        return _SessionTile(session: _sessions[index]);
      },
    );
  }

  // ─── Dialogs ─────────────────────────────────────────────

  void _showExportFeedback() {
    final course = Provider.of<CourseProvider>(context, listen: false)
            .getCourseById(widget.course.courseId) ??
        widget.course;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExportReportScreen(
          courseId: course.courseId,
          courseName: course.courseName,
          courseCode: course.courseCode,
          totalStudents: course.studentCount,
        ),
      ),
    );
  }

  void _showDeleteDialog(CourseModel course) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLg),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text(context.tr('deleteCourse')),
        content: Text(
          context.trf('deleteConfirm', {'name': course.courseName}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(context.tr('cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final courseProvider =
                  Provider.of<CourseProvider>(context, listen: false);
              final success =
                  await courseProvider.deleteCourse(course.courseId);
              if (success && mounted) {
                Navigator.of(context).pop(); // Go back to home
              }
            },
            child: Text(
              context.tr('delete'),
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════
// Supporting Widgets
// ═══════════════════════════════════════════════════════════════════════

class _StatBadge extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _StatBadge({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusSm),
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: AppColors.secondary),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 10,
                ),
          ),
        ],
      ),
    );
  }
}

class _StudentTile extends StatelessWidget {
  final String studentId;
  final int index;
  final VoidCallback onRemove;

  const _StudentTile({
    required this.studentId,
    required this.index,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingMd,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Index
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusSm,
                ),
              ),
              child: Center(
                child: Text(
                  '$index',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Student ID
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    studentId,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                  Text(
                    context.tr('studentLabel'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                ],
              ),
            ),

            // Remove button
            IconButton(
              onPressed: onRemove,
              icon: Icon(
                Icons.remove_circle_outline_rounded,
                color: AppColors.error.withValues(alpha: 0.7),
                size: 20,
              ),
              tooltip: context.tr('remove'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  final SessionModel session;

  const _SessionTile({required this.session});

  @override
  Widget build(BuildContext context) {
    final dateStr =
        DateFormat('yyyy/MM/dd').format(session.startTime);
    final timeStr = DateFormat('HH:mm').format(session.startTime);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(AppConstants.paddingMd),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Date icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: session.isActive
                    ? AppColors.success.withValues(alpha: 0.1)
                    : AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusMd,
                ),
              ),
              child: Icon(
                session.isActive
                    ? Icons.radio_button_on_rounded
                    : Icons.check_circle_outline_rounded,
                color: session.isActive
                    ? AppColors.success
                    : AppColors.secondary,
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
                  Row(
                    children: [
                      if (session.isActive)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.success.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(
                              AppConstants.borderRadiusFull,
                            ),
                          ),
                          child: Text(
                            context.tr('live'),
                            style: TextStyle(
                              color: AppColors.success,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else
                        Text(
                          session.durationString,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.textMuted),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            // Attendee count
            Column(
              children: [
                Text(
                  '${session.attendeeCount}',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                Text(
                  context.tr('present'),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 10,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
