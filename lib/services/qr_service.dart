import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../models/session_model.dart';
import '../services/firestore_service.dart';
import '../utils/constants.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// QR Code Service
/// Generates and validates dynamic QR codes for attendance sessions.
/// QR token = SHA256(qrSecret + timeSlot), refreshes every 5 seconds.
/// ═══════════════════════════════════════════════════════════════════════

class QrService {
  final FirestoreService _firestoreService = FirestoreService();

  // ═══════════════════════════════════════════════════════════════
  // QR GENERATION (Doctor Side)
  // ═══════════════════════════════════════════════════════════════

  /// Generate dynamic QR data for a session.
  ///
  /// The QR changes every 5 seconds because timeSlot changes.
  /// Returns a JSON string containing sessionId, courseId, token, timeSlot.
  String generateQrData({
    required String sessionId,
    required String courseId,
    required String qrSecret,
  }) {
    final timeSlot = _getCurrentTimeSlot();
    final token = _generateToken(qrSecret, timeSlot);

    final qrData = jsonEncode({
      'sessionId': sessionId,
      'courseId': courseId,
      'token': token,
      'timeSlot': timeSlot,
    });

    debugPrint(
      'QrService: QR generated (timeSlot=$timeSlot)',
    );
    return qrData;
  }

  // ═══════════════════════════════════════════════════════════════
  // QR VALIDATION (Student Side)
  // ═══════════════════════════════════════════════════════════════

  /// Validate scanned QR data.
  ///
  /// Checks:
  /// 1. QR JSON is valid
  /// 2. Session exists and is active
  /// 3. Token matches current or previous timeSlot (10s window)
  /// 4. Student is enrolled in the course
  /// 5. Student hasn't already recorded attendance for this session
  ///
  /// Returns a [QrValidationResult] with success/failure details.
  Future<QrValidationResult> validateQrData({
    required String qrData,
    required String studentId,
    required String studentUid,
  }) async {
    try {
      // Step 1: Parse QR JSON
      final Map<String, dynamic> data;
      try {
        data = jsonDecode(qrData) as Map<String, dynamic>;
      } catch (_) {
        return QrValidationResult.failure('qrInvalid');
      }

      final sessionId = data['sessionId'] as String?;
      final courseId = data['courseId'] as String?;
      final token = data['token'] as String?;
      final timeSlot = data['timeSlot'] as int?;

      if (sessionId == null ||
          courseId == null ||
          token == null ||
          timeSlot == null) {
        return QrValidationResult.failure('qrDataMissing');
      }

      // Step 2: Fetch session from Firestore
      final session = await _firestoreService.getSession(sessionId);
      if (session == null) {
        return QrValidationResult.failure('sessionNotFound');
      }

      // Step 3: Check session is active
      if (!session.isActive) {
        return QrValidationResult.failure('sessionEnded');
      }

      // Step 4: Validate token (allow current + previous timeSlot = 10s window)
      final qrSecret = session.qrSecret;
      final currentTimeSlot = _getCurrentTimeSlot();
      final previousTimeSlot = currentTimeSlot - 1;

      final currentToken = _generateToken(qrSecret, currentTimeSlot);
      final previousToken = _generateToken(qrSecret, previousTimeSlot);

      if (token != currentToken && token != previousToken) {
        return QrValidationResult.failure(
          'qrExpired',
        );
      }

      // Step 5: Check student is enrolled in the course
      final course = await _firestoreService.getCourse(courseId);
      if (course == null) {
        return QrValidationResult.failure('courseNotFound');
      }

      if (!course.studentIds.contains(studentId)) {
        return QrValidationResult.failure(
          'notEnrolledInCourse',
        );
      }

      // Step 6: Check student hasn't already attended this session
      final existingRecord =
          await _firestoreService.getStudentSessionAttendance(
        studentUid,
        sessionId,
      );

      if (existingRecord != null) {
        return QrValidationResult.failure(
          'attendanceAlreadyRecorded',
        );
      }

      // All checks passed!
      debugPrint('QrService: QR validated successfully for student $studentId');
      return QrValidationResult.success(
        sessionId: sessionId,
        courseId: courseId,
        session: session,
      );
    } catch (e) {
      debugPrint('QrService: Validation error - $e');
      return QrValidationResult.failure('verificationError');
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // PRIVATE HELPERS
  // ═══════════════════════════════════════════════════════════════

  /// Get the current time slot (changes every 5 seconds).
  int _getCurrentTimeSlot() {
    return (DateTime.now().millisecondsSinceEpoch /
            (AppConstants.qrRefreshIntervalSeconds * 1000))
        .floor();
  }

  /// Generate a SHA256 token from secret + timeSlot.
  String _generateToken(String qrSecret, int timeSlot) {
    final input = '$qrSecret$timeSlot';
    final bytes = utf8.encode(input);
    final hash = sha256.convert(bytes);
    return hash.toString();
  }
}

// ═══════════════════════════════════════════════════════════════════════
// QR Validation Result
// ═══════════════════════════════════════════════════════════════════════

/// Result of QR code validation.
class QrValidationResult {
  final bool isValid;
  final String message;
  final String? sessionId;
  final String? courseId;
  final SessionModel? session;

  const QrValidationResult({
    required this.isValid,
    required this.message,
    this.sessionId,
    this.courseId,
    this.session,
  });

  factory QrValidationResult.success({
    required String sessionId,
    required String courseId,
    required SessionModel session,
  }) {
    return QrValidationResult(
      isValid: true,
      message: 'verificationSuccess',
      sessionId: sessionId,
      courseId: courseId,
      session: session,
    );
  }

  factory QrValidationResult.failure(String message) {
    return QrValidationResult(
      isValid: false,
      message: message,
    );
  }
}
