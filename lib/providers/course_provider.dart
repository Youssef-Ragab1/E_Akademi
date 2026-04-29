import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/course_model.dart';
import '../services/firestore_service.dart';
import '../services/csv_service.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Course Provider
/// Manages course state using the Provider pattern (ChangeNotifier).
/// ═══════════════════════════════════════════════════════════════════════

class CourseProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final CsvService _csvService = CsvService();
  final Uuid _uuid = const Uuid();

  List<CourseModel> _courses = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _coursesSubscription;

  // ─── Getters ───────────────────────────────────────────────

  /// List of courses for the current user.
  List<CourseModel> get courses => _courses;

  /// Whether an async operation is in progress.
  bool get isLoading => _isLoading;

  /// The last error message, if any.
  String? get error => _error;

  /// Number of courses.
  int get courseCount => _courses.length;

  // ─── Load Doctor Courses ──────────────────────────────────

  /// Load and listen to real-time course updates for a doctor.
  void loadDoctorCourses(String doctorId) {
    _setLoading(true);
    _clearError();

    // Cancel existing subscription
    _coursesSubscription?.cancel();

    // Listen to real-time stream
    _coursesSubscription = _firestoreService
        .doctorCoursesStream(doctorId)
        .listen(
      (courses) {
        _courses = courses;
        _setLoading(false);
        debugPrint(
          'CourseProvider: Doctor courses updated (${courses.length})',
        );
      },
      onError: (error) {
        _setError('loadCoursesFailed');
        _setLoading(false);
        debugPrint('CourseProvider: Load doctor courses error - $error');
      },
    );
  }

  /// Load and listen to real-time course updates for a student.
  /// Uses a Firestore stream so new courses appear instantly.
  void loadStudentCourses(String studentId) {
    _setLoading(true);
    _clearError();

    debugPrint('CourseProvider: loadStudentCourses called '
        'with studentId="$studentId"');

    // Cancel existing subscription
    _coursesSubscription?.cancel();

    // Listen to real-time stream
    _coursesSubscription = _firestoreService
        .studentCoursesStream(studentId)
        .listen(
      (courses) {
        _courses = courses;
        _setLoading(false);
        debugPrint(
          'CourseProvider: Student courses updated (${courses.length})',
        );
      },
      onError: (error) {
        // Log the FULL error — this is critical for diagnosing
        // missing composite indexes (failed-precondition) which
        // silently break the entire query.
        debugPrint(
          '╔══════════════════════════════════════════════════╗\n'
          '║  CourseProvider: STREAM ERROR                     ║\n'
          '║  $error\n'
          '╚══════════════════════════════════════════════════╝',
        );

        // Fallback: try a one-time fetch so the user at least
        // sees their courses (without real-time updates).
        _fallbackLoadStudentCourses(studentId);
      },
    );
  }

  /// Fallback one-time fetch when the stream fails
  /// (e.g., missing composite Firestore index).
  Future<void> _fallbackLoadStudentCourses(String studentId) async {
    try {
      debugPrint('CourseProvider: Attempting fallback one-time fetch...');
      _courses = await _firestoreService.getStudentCourses(studentId);
      debugPrint(
        'CourseProvider: Fallback loaded ${_courses.length} courses',
      );
    } catch (e) {
      debugPrint('CourseProvider: Fallback also failed - $e');
      _setError('loadCoursesFailed');
    } finally {
      _setLoading(false);
    }
  }

  // ─── Create Course ────────────────────────────────────────

  /// Create a new course.
  Future<CourseModel?> createCourse({
    required String courseName,
    required String courseCode,
    String? description,
    required String doctorId,
    required String doctorName,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      final course = CourseModel(
        courseId: _uuid.v4(),
        courseName: courseName.trim(),
        courseCode: courseCode.trim().toUpperCase(),
        doctorId: doctorId,
        doctorName: doctorName,
        studentIds: const [],
        description: description?.trim(),
        createdAt: DateTime.now(),
      );

      await _firestoreService.createCourse(course);

      debugPrint('CourseProvider: Course created - ${course.courseId}');
      return course;
    } catch (e) {
      _setError('courseCreateFailed');
      debugPrint('CourseProvider: Create course error - $e');
      return null;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Delete Course ────────────────────────────────────────

  /// Delete a course by its ID.
  Future<bool> deleteCourse(String courseId) async {
    try {
      _setLoading(true);
      _clearError();

      await _firestoreService.deleteCourse(courseId);

      // Remove from local list
      _courses.removeWhere((c) => c.courseId == courseId);
      notifyListeners();

      debugPrint('CourseProvider: Course deleted - $courseId');
      return true;
    } catch (e) {
      _setError('deleteCourseFailed');
      debugPrint('CourseProvider: Delete course error - $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Import Students from CSV ─────────────────────────────

  /// Import student IDs from a CSV file and add them to a course.
  ///
  /// Returns the number of students imported successfully.
  Future<int> importStudentsFromCsv(
    String courseId,
    File csvFile,
  ) async {
    try {
      _setLoading(true);
      _clearError();

      // Parse CSV
      final List<Map<String, String>> students =
          await _csvService.importStudentsFromCsv(csvFile);

      // Extract student IDs
      final List<String> studentIds = students
          .map((s) => s['studentId']!)
          .where((id) => id.isNotEmpty)
          .toList();

      if (studentIds.isEmpty) {
        throw Exception('noValidStudentIds');
      }

      // Remove duplicates
      final List<String> uniqueIds = studentIds.toSet().toList();

      // Add to course
      await _firestoreService.addStudentsToCourse(courseId, uniqueIds);

      debugPrint(
        'CourseProvider: Imported ${uniqueIds.length} students '
        'to course $courseId',
      );
      return uniqueIds.length;
    } catch (e) {
      _setError('importFailed');
      debugPrint('CourseProvider: Import students error - $e');
      return 0;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Add Students Manually ────────────────────────────────

  /// Add student IDs to a course manually.
  Future<bool> addStudentsToCourse(
    String courseId,
    List<String> studentIds,
  ) async {
    try {
      _clearError();
      await _firestoreService.addStudentsToCourse(courseId, studentIds);
      debugPrint('CourseProvider: Added ${studentIds.length} students');
      return true;
    } catch (e) {
      _setError('addStudentsFailed');
      return false;
    }
  }

  // ─── Remove Student ───────────────────────────────────────

  /// Remove a student from a course.
  Future<bool> removeStudentFromCourse(
    String courseId,
    String studentId,
  ) async {
    try {
      _clearError();
      await _firestoreService.removeStudentFromCourse(courseId, studentId);
      debugPrint(
        'CourseProvider: Removed student $studentId from $courseId',
      );
      return true;
    } catch (e) {
      _setError('removeStudentFailed');
      return false;
    }
  }

  // ─── Get Course by ID ─────────────────────────────────────

  /// Get a specific course by its ID from the cached list.
  CourseModel? getCourseById(String courseId) {
    try {
      return _courses.firstWhere((c) => c.courseId == courseId);
    } catch (_) {
      return null;
    }
  }

  // ─── Clear Error ──────────────────────────────────────────

  void clearError() {
    _clearError();
  }

  // ─── Dispose ──────────────────────────────────────────────

  @override
  void dispose() {
    _coursesSubscription?.cancel();
    super.dispose();
  }

  // ─── Private Helpers ──────────────────────────────────────

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String message) {
    _error = message;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
  }
}
