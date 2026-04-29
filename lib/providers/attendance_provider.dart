import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';
import '../models/attendance_model.dart';
import '../models/session_model.dart';
import '../services/firestore_service.dart';
import '../services/csv_service.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Attendance Provider
/// Manages attendance data, statistics, and CSV export.
/// ═══════════════════════════════════════════════════════════════════════

class AttendanceProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final CsvService _csvService = CsvService();

  // ─── State ───────────────────────────────────────────────
  List<AttendanceModel> _sessionAttendance = [];
  List<AttendanceModel> _courseAttendance = [];
  List<SessionModel> _courseSessions = [];
  Map<String, dynamic>? _courseStatistics;
  bool _isLoading = false;
  String? _error;

  // ─── Getters ─────────────────────────────────────────────

  List<AttendanceModel> get sessionAttendance => _sessionAttendance;
  List<AttendanceModel> get courseAttendance => _courseAttendance;
  List<SessionModel> get courseSessions => _courseSessions;
  Map<String, dynamic>? get courseStatistics => _courseStatistics;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // ═══════════════════════════════════════════════════════════
  // LOAD DATA
  // ═══════════════════════════════════════════════════════════

  /// Load attendance records for a specific session.
  Future<void> loadSessionAttendance(String sessionId) async {
    try {
      _setLoading(true);
      _clearError();

      _sessionAttendance =
          await _firestoreService.getSessionAttendance(sessionId);

      debugPrint(
        'AttendanceProvider: Loaded ${_sessionAttendance.length} '
        'records for session $sessionId',
      );
    } catch (e) {
      _setError('loadAttendanceFailed');
      debugPrint('AttendanceProvider: Load session attendance error - $e');
    } finally {
      _setLoading(false);
    }
  }

  /// Load all attendance records and sessions for a course.
  Future<void> loadCourseAttendance(String courseId) async {
    try {
      _setLoading(true);
      _clearError();

      // Fetch sessions and attendance in parallel
      final results = await Future.wait([
        _firestoreService.getCourseSessions(courseId),
        _firestoreService.getCourseAttendance(courseId),
      ]);

      _courseSessions = results[0] as List<SessionModel>;
      _courseAttendance = results[1] as List<AttendanceModel>;

      // Calculate statistics
      _courseStatistics = _calculateStatistics();

      debugPrint(
        'AttendanceProvider: Loaded ${_courseSessions.length} sessions, '
        '${_courseAttendance.length} records for course $courseId',
      );
    } catch (e) {
      _setError('loadCourseDataFailed');
      debugPrint('AttendanceProvider: Load course attendance error - $e');
    } finally {
      _setLoading(false);
    }
  }

  // ═══════════════════════════════════════════════════════════
  // STATISTICS
  // ═══════════════════════════════════════════════════════════

  /// Calculate course-level attendance statistics.
  Map<String, dynamic> _calculateStatistics() {
    final totalSessions = _courseSessions.length;
    if (totalSessions == 0) {
      return {
        'totalSessions': 0,
        'averageAttendance': 0.0,
        'highestSession': null,
        'lowestSession': null,
        'studentSummary': <String, Map<String, dynamic>>{},
      };
    }

    // Group attendance by session
    final Map<String, List<AttendanceModel>> bySession = {};
    for (final record in _courseAttendance) {
      bySession.putIfAbsent(record.sessionId, () => []).add(record);
    }

    // Find highest/lowest attendance sessions
    String? highestSessionId;
    String? lowestSessionId;
    int highestCount = -1;
    int lowestCount = 999999;

    for (final session in _courseSessions) {
      final records = bySession[session.sessionId] ?? [];
      final presentCount =
          records.where((r) => r.isPresent).length;

      if (presentCount > highestCount) {
        highestCount = presentCount;
        highestSessionId = session.sessionId;
      }
      if (presentCount < lowestCount) {
        lowestCount = presentCount;
        lowestSessionId = session.sessionId;
      }
    }

    // Build student summary: studentId → { name, presentCount }
    final Map<String, Map<String, dynamic>> studentSummary = {};

    for (final record in _courseAttendance) {
      if (!studentSummary.containsKey(record.studentId)) {
        studentSummary[record.studentId] = {
          'name': record.studentName,
          'presentCount': 0,
        };
      }

      if (record.isPresent) {
        studentSummary[record.studentId]!['presentCount'] =
            (studentSummary[record.studentId]!['presentCount'] as int) + 1;
      }
    }

    // Average attendance rate
    final totalPresent =
        _courseAttendance.where((r) => r.isPresent).length;
    final averagePerSession = totalSessions > 0
        ? totalPresent / totalSessions
        : 0.0;

    return {
      'totalSessions': totalSessions,
      'totalPresent': totalPresent,
      'averageAttendance': averagePerSession,
      'highestSessionId': highestSessionId,
      'highestCount': highestCount < 0 ? 0 : highestCount,
      'lowestSessionId': lowestSessionId,
      'lowestCount': lowestCount == 999999 ? 0 : lowestCount,
      'studentSummary': studentSummary,
    };
  }

  // ═══════════════════════════════════════════════════════════
  // ATTENDANCE RECORDS
  // ═══════════════════════════════════════════════════════════

  /// Create a new attendance record.
  Future<bool> createAttendanceRecord(AttendanceModel record) async {
    try {
      _clearError();
      await _firestoreService.createAttendance(record);
      return true;
    } catch (e) {
      _setError('createAttendanceFailed');
      debugPrint('AttendanceProvider: Create attendance record error - $e');
      return false;
    }
  }

  /// Update an existing attendance record.
  Future<bool> updateAttendanceRecord(AttendanceModel record) async {
    try {
      _clearError();
      await _firestoreService.updateAttendance(record);
      return true;
    } catch (e) {
      _setError('updateAttendanceFailed');
      debugPrint('AttendanceProvider: Update attendance record error - $e');
      return false;
    }
  }

  // ═══════════════════════════════════════════════════════════
  // CSV EXPORT
  // ═══════════════════════════════════════════════════════════

  /// Export detailed attendance CSV for a course.
  Future<String?> exportAttendanceCsv(
    String courseId,
    String courseName,
  ) async {
    try {
      _setLoading(true);
      _clearError();

      // Make sure data is loaded
      if (_courseAttendance.isEmpty || _courseSessions.isEmpty) {
        await loadCourseAttendance(courseId);
      }

      // Export detailed records
      final filePath = await _csvService.exportAttendanceCsv(
        courseId: courseId,
        courseName: courseName,
        records: _courseAttendance,
      );

      debugPrint('AttendanceProvider: CSV exported to $filePath');
      return filePath;
    } catch (e) {
      _setError('exportReportFailed');
      debugPrint('AttendanceProvider: Export CSV error - $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Export summary attendance CSV for a course.
  Future<String?> exportSummaryCsv(
    String courseId,
    String courseName,
  ) async {
    try {
      _setLoading(true);
      _clearError();

      // Make sure data is loaded
      if (_courseAttendance.isEmpty || _courseSessions.isEmpty) {
        await loadCourseAttendance(courseId);
      }

      final stats = _courseStatistics ?? _calculateStatistics();
      final studentSummary =
          stats['studentSummary'] as Map<String, Map<String, dynamic>>;

      final filePath = await _csvService.exportAttendanceSummary(
        courseName: courseName,
        totalSessions: stats['totalSessions'] as int,
        studentSummary: studentSummary,
      );

      debugPrint('AttendanceProvider: Summary CSV exported to $filePath');
      return filePath;
    } catch (e) {
      _setError('exportSummaryFailed');
      debugPrint('AttendanceProvider: Export summary error - $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  /// Share a file via system share dialog.
  Future<void> shareFile(String filePath) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(filePath)],
          text: 'Attendance Report',
        ),
      );
    } catch (e) {
      debugPrint('AttendanceProvider: Share error - $e');
      _setError('shareFileFailed');
      notifyListeners();
    }
  }

  // ═══════════════════════════════════════════════════════════
  // HELPERS
  // ═══════════════════════════════════════════════════════════

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _error = message;
    debugPrint('AttendanceProvider: $message');
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }

  /// Clear all loaded data.
  void clear() {
    _sessionAttendance = [];
    _courseAttendance = [];
    _courseSessions = [];
    _courseStatistics = null;
    _error = null;
    notifyListeners();
  }
}
