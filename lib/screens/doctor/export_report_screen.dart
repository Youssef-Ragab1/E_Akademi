import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../utils/translation_helper.dart';
import '../../providers/attendance_provider.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Export Report Screen
/// Displays attendance statistics, a student attendance table,
/// and provides CSV export/share functionality for doctors.
/// ═══════════════════════════════════════════════════════════════════════

class ExportReportScreen extends StatefulWidget {
  final String courseId;
  final String courseName;
  final String courseCode;
  final int totalStudents;

  const ExportReportScreen({
    super.key,
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.totalStudents,
  });

  @override
  State<ExportReportScreen> createState() => _ExportReportScreenState();
}

class _ExportReportScreenState extends State<ExportReportScreen> {
  // Sort options
  _SortBy _sortBy = _SortBy.name;
  bool _sortAscending = true;

  @override
  void initState() {
    super.initState();
    // Load data on screen open
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AttendanceProvider>(context, listen: false)
          .loadCourseAttendance(widget.courseId);
    });
  }

  // ═══════════════════════════════════════════════════════════
  // EXPORT ACTIONS
  // ═══════════════════════════════════════════════════════════

  Future<void> _exportDetailedCsv() async {
    final provider =
        Provider.of<AttendanceProvider>(context, listen: false);

    final filePath = await provider.exportAttendanceCsv(
      widget.courseId,
      widget.courseName,
    );

    if (!mounted) return;

    if (filePath != null) {
      _showExportSuccess(filePath, context.tr('detailedReport'));
    } else {
      _showExportError(context.tr(provider.error ?? 'exportFailed'));
    }
  }

  Future<void> _exportSummaryCsv() async {
    final provider =
        Provider.of<AttendanceProvider>(context, listen: false);

    final filePath = await provider.exportSummaryCsv(
      widget.courseId,
      widget.courseName,
    );

    if (!mounted) return;

    if (filePath != null) {
      _showExportSuccess(filePath, context.tr('attendanceSummaryReport'));
    } else {
      _showExportError(context.tr(provider.error ?? 'exportFailed'));
    }
  }

  void _showExportSuccess(String filePath, String reportType) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.paddingLg,
          AppConstants.paddingMd,
          AppConstants.paddingLg,
          AppConstants.paddingXl,
        ),
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppConstants.borderRadiusXl),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 24),

            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 36,
              ),
            ),
            const SizedBox(height: 16),

            Text(
              '${context.tr('reportCreatedSuccess')} - $reportType',
              style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 24),

            // Share button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Provider.of<AttendanceProvider>(context, listen: false)
                      .shareFile(filePath);
                },
                icon: const Icon(Icons.share_rounded, size: 20),
                label: Text(
                  context.tr('shareFile'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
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
            ),
            const SizedBox(height: 10),

            // Done button
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(),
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
                  context.tr('done'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showExportError(String message) {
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
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════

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
        title: Text(context.tr('attendanceReport')),
        centerTitle: true,
      ),
      body: Consumer<AttendanceProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.courseStatistics == null) {
            return _buildLoading();
          }

          if (provider.error != null && provider.courseStatistics == null) {
            return _buildError(provider);
          }

          return _buildContent(provider);
        },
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
            context.tr('loadingReport'),
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }

  // ─── Error ───────────────────────────────────────────────

  Widget _buildError(AttendanceProvider provider) {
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
              context.tr(provider.error!),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () =>
                  provider.loadCourseAttendance(widget.courseId),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.tr('retryButton')),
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

  Widget _buildContent(AttendanceProvider provider) {
    final stats = provider.courseStatistics ?? {};
    final totalSessions = stats['totalSessions'] as int? ?? 0;
    final studentSummary =
        stats['studentSummary'] as Map<String, Map<String, dynamic>>? ?? {};

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () =>
                provider.loadCourseAttendance(widget.courseId),
            color: AppColors.primary,
            child: ListView(
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              children: [
                // Course header
                _buildCourseHeader(),

                const SizedBox(height: 16),

                // Statistics cards
                _buildStatisticsSection(stats),

                const SizedBox(height: 16),

                // Student table
                _buildStudentTable(
                  studentSummary,
                  totalSessions,
                ),
              ],
            ),
          ),
        ),

        // Export buttons at bottom
        _buildExportButtons(provider),
      ],
    );
  }

  // ─── Course Header ───────────────────────────────────────

  Widget _buildCourseHeader() {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primary.withValues(alpha: 0.08),
            AppColors.primaryLight.withValues(alpha: 0.04),
          ],
        ),
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusLg),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMd,
              ),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.courseName,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.courseCode} • ${widget.totalStudents} ${context.tr('studentCount')}',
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

  // ─── Statistics ──────────────────────────────────────────

  Widget _buildStatisticsSection(Map<String, dynamic> stats) {
    final totalSessions = stats['totalSessions'] as int? ?? 0;
    final highestCount = stats['highestCount'] as int? ?? 0;
    final lowestCount = stats['lowestCount'] as int? ?? 0;

    // Calculate average attendance rate
    final studentSummary =
        stats['studentSummary'] as Map<String, Map<String, dynamic>>? ?? {};
    double avgRate = 0;
    if (studentSummary.isNotEmpty && totalSessions > 0) {
      int totalPresent = 0;
      for (final data in studentSummary.values) {
        totalPresent += data['presentCount'] as int;
      }
      avgRate = totalPresent / (studentSummary.length * totalSessions) * 100;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.tr('statistics'),
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),

        // Stats grid
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.calendar_today_rounded,
                label: context.tr('lectures'),
                value: '$totalSessions',
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatCard(
                icon: Icons.trending_up_rounded,
                label: context.tr('attendanceAverage'),
                value: '${avgRate.toStringAsFixed(1)}%',
                color: _getAttendanceColor(avgRate),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                icon: Icons.arrow_upward_rounded,
                label: context.tr('highestAttendance'),
                value: '$highestCount',
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildStatCard(
                icon: Icons.arrow_downward_rounded,
                label: context.tr('lowestAttendance'),
                value: '$lowestCount',
                color: AppColors.error,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
        ],
      ),
    );
  }

  // ─── Student Table ───────────────────────────────────────

  Widget _buildStudentTable(
    Map<String, Map<String, dynamic>> studentSummary,
    int totalSessions,
  ) {
    if (studentSummary.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppConstants.paddingXl),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusLg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.people_outline_rounded,
              size: 48,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              context.tr('noAttendanceData'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                  ),
            ),
          ],
        ),
      );
    }

    // Build sorted list
    final entries = studentSummary.entries.toList();
    _sortEntries(entries, totalSessions);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header row
        Row(
          children: [
            Text(
              context.tr('attendanceTable'),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const Spacer(),
            // Sort button
            PopupMenuButton<_SortBy>(
              onSelected: (value) {
                setState(() {
                  if (_sortBy == value) {
                    _sortAscending = !_sortAscending;
                  } else {
                    _sortBy = value;
                    _sortAscending = true;
                  }
                });
              },
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusSm,
                  ),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.sort_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              color: AppColors.surface,
              itemBuilder: (_) => [
                _buildSortItem(_SortBy.name, context.tr('sortByName')),
                _buildSortItem(_SortBy.id, context.tr('sortById')),
                _buildSortItem(_SortBy.attendance, context.tr('sortByAttendance')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Table header
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.paddingMd,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppConstants.borderRadiusMd),
            ),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 80,
                child: Text(
                  context.tr('idNumber'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  context.tr('nameColumn'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
              SizedBox(
                width: 50,
                child: Text(
                  context.tr('presentColumn'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              SizedBox(
                width: 55,
                child: Text(
                  context.tr('rateColumn'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),

        // Table rows
        Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(AppConstants.borderRadiusMd),
            ),
            border: Border.all(color: AppColors.border),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: entries.length,
            separatorBuilder: (context, index) => const Divider(
              height: 1,
              color: AppColors.border,
            ),
            itemBuilder: (context, index) {
              final entry = entries[index];
              final studentId = entry.key;
              final data = entry.value;
              final presentCount = data['presentCount'] as int;
              final rate = totalSessions > 0
                  ? (presentCount / totalSessions * 100)
                  : 0.0;

              return _buildStudentRow(
                studentId: studentId,
                name: data['name'] as String? ?? '',
                presentCount: presentCount,
                totalSessions: totalSessions,
                rate: rate,
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStudentRow({
    required String studentId,
    required String name,
    required int presentCount,
    required int totalSessions,
    required double rate,
  }) {
    final color = _getAttendanceColor(rate);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMd,
        vertical: 10,
      ),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              studentId,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
                fontFamily: 'monospace',
              ),
            ),
          ),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(
            width: 50,
            child: Text(
              '$presentCount/$totalSessions',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(
            width: 55,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusFull,
                ),
              ),
              child: Text(
                '${rate.toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Export Buttons ──────────────────────────────────────

  Widget _buildExportButtons(AttendanceProvider provider) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.paddingLg,
        AppConstants.paddingMd,
        AppConstants.paddingLg,
        AppConstants.paddingXl,
      ),
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          // Summary export
          Expanded(
            child: OutlinedButton.icon(
              onPressed: provider.isLoading ? null : _exportSummaryCsv,
              icon: const Icon(Icons.summarize_rounded, size: 18),
              label: Text(
                context.tr('summary'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(
                    AppConstants.borderRadiusMd,
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Detailed export
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: provider.isLoading ? null : _exportDetailedCsv,
              icon: provider.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.file_download_rounded, size: 20),
              label: Text(
                provider.isLoading ? context.tr('exportingCsv') : context.tr('exportCsv'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor:
                    AppColors.primary.withValues(alpha: 0.5),
                disabledForegroundColor: Colors.white70,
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

  // ═══════════════════════════════════════════════════════════
  // HELPERS
  // ═══════════════════════════════════════════════════════════

  void _sortEntries(
    List<MapEntry<String, Map<String, dynamic>>> entries,
    int totalSessions,
  ) {
    entries.sort((a, b) {
      int result;
      switch (_sortBy) {
        case _SortBy.name:
          result = (a.value['name'] as String? ?? '')
              .compareTo(b.value['name'] as String? ?? '');
          break;
        case _SortBy.id:
          result = a.key.compareTo(b.key);
          break;
        case _SortBy.attendance:
          result = (a.value['presentCount'] as int)
              .compareTo(b.value['presentCount'] as int);
          break;
      }
      return _sortAscending ? result : -result;
    });
  }

  PopupMenuItem<_SortBy> _buildSortItem(_SortBy value, String label) {
    final isSelected = _sortBy == value;
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Text(
            label,
            style: TextStyle(
              color: isSelected ? AppColors.primary : AppColors.textPrimary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          if (isSelected) ...[
            const Spacer(),
            Icon(
              _sortAscending
                  ? Icons.arrow_upward_rounded
                  : Icons.arrow_downward_rounded,
              size: 16,
              color: AppColors.primary,
            ),
          ],
        ],
      ),
    );
  }

  Color _getAttendanceColor(double percentage) {
    if (percentage >= 75) return AppColors.success;
    if (percentage >= 50) return AppColors.warning;
    return AppColors.error;
  }
}

// ─── Sort Enum ──────────────────────────────────────────────
enum _SortBy { name, id, attendance }
