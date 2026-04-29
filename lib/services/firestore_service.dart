import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../models/course_model.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';
import '../utils/constants.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Firestore Service
/// Handles all Firestore CRUD operations for the Smart Attendance System.
/// ═══════════════════════════════════════════════════════════════════════

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ─── Collection References ─────────────────────────────────

  CollectionReference<Map<String, dynamic>> get _usersRef =>
      _firestore.collection(AppConstants.usersCollection);

  CollectionReference<Map<String, dynamic>> get _coursesRef =>
      _firestore.collection(AppConstants.coursesCollection);

  CollectionReference<Map<String, dynamic>> get _sessionsRef =>
      _firestore.collection(AppConstants.sessionsCollection);

  CollectionReference<Map<String, dynamic>> get _attendanceRef =>
      _firestore.collection(AppConstants.attendanceCollection);

  // ═══════════════════════════════════════════════════════════
  // USER OPERATIONS
  // ═══════════════════════════════════════════════════════════

  /// Create a new user document in Firestore.
  Future<void> createUser(UserModel user) async {
    try {
      await _usersRef.doc(user.uid).set(user.toMap());
      debugPrint('FirestoreService: User created - ${user.uid}');
    } catch (e) {
      debugPrint('FirestoreService: Create user error - $e');
      rethrow;
    }
  }

  /// Get a user by their Firebase Auth UID.
  Future<UserModel?> getUser(String uid) async {
    try {
      final doc = await _usersRef.doc(uid).get();
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromMap(doc.data()!);
    } catch (e) {
      debugPrint('FirestoreService: Get user error - $e');
      rethrow;
    }
  }

  /// Get a user by their student university ID number.
  Future<UserModel?> getUserByStudentId(String studentId) async {
    try {
      final query = await _usersRef
          .where('studentId', isEqualTo: studentId)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;
      return UserModel.fromMap(query.docs.first.data());
    } catch (e) {
      debugPrint('FirestoreService: Get user by studentId error - $e');
      rethrow;
    }
  }

  /// Update a user document in Firestore.
  Future<void> updateUser(UserModel user) async {
    try {
      await _usersRef.doc(user.uid).update(user.toMap());
      debugPrint('FirestoreService: User updated - ${user.uid}');
    } catch (e) {
      debugPrint('FirestoreService: Update user error - $e');
      rethrow;
    }
  }

  /// Update face registration data (embeddings + image URLs).
  Future<void> updateFaceData(
    String uid,
    List<List<double>> embeddings,
    List<String> imageUrls,
  ) async {
    try {
      // Convert to Map to avoid Firestore nested array restriction
      final Map<String, List<double>> embeddingsMap = {};
      for (int i = 0; i < embeddings.length; i++) {
        embeddingsMap[i.toString()] = embeddings[i];
      }

      await _usersRef.doc(uid).update({
        'faceEmbeddings': embeddingsMap,
        'faceImageUrls': imageUrls,
        'isRegistered': embeddings.isNotEmpty,
      });
      debugPrint(
        'FirestoreService: Face data updated - $uid '
        '(${embeddings.length} embeddings)',
      );
    } catch (e) {
      debugPrint('FirestoreService: Update face data error - $e');
      rethrow;
    }
  }

  /// Stream of user document changes (real-time updates).
  Stream<UserModel?> userStream(String uid) {
    return _usersRef.doc(uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromMap(doc.data()!);
    });
  }

  // ═══════════════════════════════════════════════════════════
  // COURSE OPERATIONS
  // ═══════════════════════════════════════════════════════════

  /// Create a new course document.
  Future<void> createCourse(CourseModel course) async {
    try {
      await _coursesRef.doc(course.courseId).set(course.toMap());
      debugPrint('FirestoreService: Course created - ${course.courseId}');
    } catch (e) {
      debugPrint('FirestoreService: Create course error - $e');
      rethrow;
    }
  }

  /// Get a course by its ID.
  Future<CourseModel?> getCourse(String courseId) async {
    try {
      final doc = await _coursesRef.doc(courseId).get();
      if (!doc.exists || doc.data() == null) return null;
      return CourseModel.fromMap(doc.data()!);
    } catch (e) {
      debugPrint('FirestoreService: Get course error - $e');
      rethrow;
    }
  }

  /// Get all courses created by a specific doctor.
  Future<List<CourseModel>> getDoctorCourses(String doctorId) async {
    try {
      final query = await _coursesRef
          .where('doctorId', isEqualTo: doctorId)
          .orderBy('createdAt', descending: true)
          .get();

      return query.docs
          .map((doc) => CourseModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('FirestoreService: Get doctor courses error - $e');
      rethrow;
    }
  }

  /// Get all courses a student is enrolled in (by student university ID).
  Future<List<CourseModel>> getStudentCourses(String studentId) async {
    try {
      final query = await _coursesRef
          .where('studentIds', arrayContains: studentId)
          .orderBy('createdAt', descending: true)
          .get();

      return query.docs
          .map((doc) => CourseModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('FirestoreService: Get student courses error - $e');
      rethrow;
    }
  }

  /// Update a course document.
  Future<void> updateCourse(CourseModel course) async {
    try {
      await _coursesRef.doc(course.courseId).update(course.toMap());
      debugPrint('FirestoreService: Course updated - ${course.courseId}');
    } catch (e) {
      debugPrint('FirestoreService: Update course error - $e');
      rethrow;
    }
  }

  /// Add students to a course by their university ID numbers.
  Future<void> addStudentsToCourse(
    String courseId,
    List<String> studentIds,
  ) async {
    try {
      await _coursesRef.doc(courseId).update({
        'studentIds': FieldValue.arrayUnion(studentIds),
      });
      debugPrint(
        'FirestoreService: Added ${studentIds.length} students to $courseId',
      );
    } catch (e) {
      debugPrint('FirestoreService: Add students to course error - $e');
      rethrow;
    }
  }

  /// Remove a student from a course.
  Future<void> removeStudentFromCourse(
    String courseId,
    String studentId,
  ) async {
    try {
      await _coursesRef.doc(courseId).update({
        'studentIds': FieldValue.arrayRemove([studentId]),
      });
      debugPrint(
        'FirestoreService: Removed student $studentId from $courseId',
      );
    } catch (e) {
      debugPrint('FirestoreService: Remove student from course error - $e');
      rethrow;
    }
  }

  /// Delete a course.
  Future<void> deleteCourse(String courseId) async {
    try {
      await _coursesRef.doc(courseId).delete();
      debugPrint('FirestoreService: Course deleted - $courseId');
    } catch (e) {
      debugPrint('FirestoreService: Delete course error - $e');
      rethrow;
    }
  }

  /// Stream of courses for a doctor (real-time updates).
  Stream<List<CourseModel>> doctorCoursesStream(String doctorId) {
    debugPrint(
      'FirestoreService: Starting doctor courses stream (doctorId=$doctorId)',
    );
    return _coursesRef
        .where('doctorId', isEqualTo: doctorId)
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      debugPrint(
        'FirestoreService: Doctor stream received '
        '${snapshot.docs.length} docs '
        '(fromCache: ${snapshot.metadata.isFromCache})',
      );
      return snapshot.docs
          .map((doc) => CourseModel.fromMap(doc.data()))
          .toList();
    });
  }

  /// Stream of courses for a student (real-time updates).
  /// Listens to courses where the student's university ID is in studentIds.
  Stream<List<CourseModel>> studentCoursesStream(String studentId) {
    debugPrint(
      'FirestoreService: Starting student courses stream '
      '(studentId=$studentId)',
    );
    return _coursesRef
        .where('studentIds', arrayContains: studentId)
        .orderBy('createdAt', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
      debugPrint(
        'FirestoreService: Student stream received '
        '${snapshot.docs.length} docs '
        '(fromCache: ${snapshot.metadata.isFromCache})',
      );
      return snapshot.docs
          .map((doc) => CourseModel.fromMap(doc.data()))
          .toList();
    });
  }

  // ═══════════════════════════════════════════════════════════
  // SESSION OPERATIONS
  // ═══════════════════════════════════════════════════════════

  /// Create a new attendance session.
  Future<void> createSession(SessionModel session) async {
    try {
      await _sessionsRef.doc(session.sessionId).set(session.toMap());
      debugPrint('FirestoreService: Session created - ${session.sessionId}');
    } catch (e) {
      debugPrint('FirestoreService: Create session error - $e');
      rethrow;
    }
  }

  /// Get a session by its ID.
  Future<SessionModel?> getSession(String sessionId) async {
    try {
      final doc = await _sessionsRef.doc(sessionId).get();
      if (!doc.exists || doc.data() == null) return null;
      return SessionModel.fromMap(doc.data()!);
    } catch (e) {
      debugPrint('FirestoreService: Get session error - $e');
      rethrow;
    }
  }

  /// Get all sessions for a specific course.
  Future<List<SessionModel>> getCourseSessions(String courseId) async {
    try {
      final query = await _sessionsRef
          .where('courseId', isEqualTo: courseId)
          .orderBy('startTime', descending: true)
          .get();

      return query.docs
          .map((doc) => SessionModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('FirestoreService: Get course sessions error - $e');
      rethrow;
    }
  }

  /// Get active sessions for a course (isActive == true).
  Future<SessionModel?> getActiveSession(String courseId) async {
    try {
      final query = await _sessionsRef
          .where('courseId', isEqualTo: courseId)
          .where('isActive', isEqualTo: true)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;
      return SessionModel.fromMap(query.docs.first.data());
    } catch (e) {
      debugPrint('FirestoreService: Get active session error - $e');
      rethrow;
    }
  }

  /// Update a session document.
  Future<void> updateSession(SessionModel session) async {
    try {
      await _sessionsRef.doc(session.sessionId).update(session.toMap());
      debugPrint('FirestoreService: Session updated - ${session.sessionId}');
    } catch (e) {
      debugPrint('FirestoreService: Update session error - $e');
      rethrow;
    }
  }

  /// End a session (set isActive to false and record endTime).
  Future<void> endSession(String sessionId) async {
    try {
      await _sessionsRef.doc(sessionId).update({
        'isActive': false,
        'endTime': Timestamp.fromDate(DateTime.now()),
      });
      debugPrint('FirestoreService: Session ended - $sessionId');
    } catch (e) {
      debugPrint('FirestoreService: End session error - $e');
      rethrow;
    }
  }

  /// Increment attendee count for a session.
  Future<void> incrementAttendeeCount(String sessionId) async {
    try {
      await _sessionsRef.doc(sessionId).update({
        'attendeeCount': FieldValue.increment(1),
      });
    } catch (e) {
      debugPrint('FirestoreService: Increment attendee count error - $e');
      rethrow;
    }
  }

  /// Stream of a specific session (real-time updates).
  Stream<SessionModel?> sessionStream(String sessionId) {
    return _sessionsRef.doc(sessionId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return SessionModel.fromMap(doc.data()!);
    });
  }

  // ═══════════════════════════════════════════════════════════
  // ATTENDANCE OPERATIONS
  // ═══════════════════════════════════════════════════════════

  /// Create a new attendance record.
  Future<void> createAttendance(AttendanceModel attendance) async {
    try {
      await _attendanceRef
          .doc(attendance.recordId)
          .set(attendance.toMap());
      debugPrint(
        'FirestoreService: Attendance created - ${attendance.recordId}',
      );
    } catch (e) {
      debugPrint('FirestoreService: Create attendance error - $e');
      rethrow;
    }
  }

  /// Get an attendance record by its ID.
  Future<AttendanceModel?> getAttendance(String recordId) async {
    try {
      final doc = await _attendanceRef.doc(recordId).get();
      if (!doc.exists || doc.data() == null) return null;
      return AttendanceModel.fromMap(doc.data()!);
    } catch (e) {
      debugPrint('FirestoreService: Get attendance error - $e');
      rethrow;
    }
  }

  /// Get all attendance records for a session.
  Future<List<AttendanceModel>> getSessionAttendance(
    String sessionId,
  ) async {
    try {
      final query = await _attendanceRef
          .where('sessionId', isEqualTo: sessionId)
          .orderBy('timestamp', descending: true)
          .get();

      return query.docs
          .map((doc) => AttendanceModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('FirestoreService: Get session attendance error - $e');
      rethrow;
    }
  }

  /// Get all attendance records for a course (across all sessions).
  Future<List<AttendanceModel>> getCourseAttendance(String courseId) async {
    try {
      final query = await _attendanceRef
          .where('courseId', isEqualTo: courseId)
          .orderBy('timestamp', descending: true)
          .get();

      return query.docs
          .map((doc) => AttendanceModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('FirestoreService: Get course attendance error - $e');
      rethrow;
    }
  }

  /// Get all attendance records for a student in a specific course.
  Future<List<AttendanceModel>> getStudentCourseAttendance(
    String studentUid,
    String courseId,
  ) async {
    try {
      final query = await _attendanceRef
          .where('studentUid', isEqualTo: studentUid)
          .where('courseId', isEqualTo: courseId)
          .orderBy('timestamp', descending: true)
          .get();

      return query.docs
          .map((doc) => AttendanceModel.fromMap(doc.data()))
          .toList();
    } catch (e) {
      debugPrint('FirestoreService: Get student attendance error - $e');
      rethrow;
    }
  }

  /// Check if a student already has an attendance record for a session.
  Future<AttendanceModel?> getStudentSessionAttendance(
    String studentUid,
    String sessionId,
  ) async {
    try {
      final query = await _attendanceRef
          .where('studentUid', isEqualTo: studentUid)
          .where('sessionId', isEqualTo: sessionId)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;
      return AttendanceModel.fromMap(query.docs.first.data());
    } catch (e) {
      debugPrint(
        'FirestoreService: Get student session attendance error - $e',
      );
      rethrow;
    }
  }

  /// Update an attendance record.
  Future<void> updateAttendance(AttendanceModel attendance) async {
    try {
      await _attendanceRef
          .doc(attendance.recordId)
          .update(attendance.toMap());
      debugPrint(
        'FirestoreService: Attendance updated - ${attendance.recordId}',
      );
    } catch (e) {
      debugPrint('FirestoreService: Update attendance error - $e');
      rethrow;
    }
  }

  /// Stream of attendance records for a session (real-time).
  Stream<List<AttendanceModel>> sessionAttendanceStream(String sessionId) {
    return _attendanceRef
        .where('sessionId', isEqualTo: sessionId)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AttendanceModel.fromMap(doc.data()))
            .toList());
  }

  /// Get total attendance count for a student across all courses.
  Future<int> getStudentTotalAttendance(String studentUid) async {
    try {
      final query = await _attendanceRef
          .where('studentUid', isEqualTo: studentUid)
          .where('status', isEqualTo: 'present')
          .get();

      return query.docs.length;
    } catch (e) {
      debugPrint('FirestoreService: Get total attendance error - $e');
      return 0;
    }
  }
}
