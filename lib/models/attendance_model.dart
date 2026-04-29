import 'package:cloud_firestore/cloud_firestore.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Attendance Model
/// Represents a single attendance record for a student in a session.
/// ═══════════════════════════════════════════════════════════════════════

class AttendanceModel {
  final String recordId;
  final String sessionId;
  final String courseId;
  final String studentId; // University student ID number
  final String studentUid; // Firebase Auth UID
  final String studentName;
  final bool qrVerified; // QR scan verified
  final bool faceVerified; // Face match verified
  final double confidenceScore; // Face match confidence (> 0.95 required)
  final DateTime timestamp;
  final String status; // 'present', 'failed_face', 'pending'

  const AttendanceModel({
    required this.recordId,
    required this.sessionId,
    required this.courseId,
    required this.studentId,
    required this.studentUid,
    required this.studentName,
    this.qrVerified = false,
    this.faceVerified = false,
    this.confidenceScore = 0.0,
    required this.timestamp,
    this.status = 'pending',
  });

  /// Whether attendance is fully verified (both QR + face)
  bool get isFullyVerified => qrVerified && faceVerified;

  /// Whether the student is marked present
  bool get isPresent => status == 'present';

  /// Whether face verification failed
  bool get isFailedFace => status == 'failed_face';

  /// Whether attendance is still pending
  bool get isPending => status == 'pending';

  /// Confidence score as percentage string (e.g., "97.5%")
  String get confidencePercentage =>
      '${(confidenceScore * 100).toStringAsFixed(1)}%';

  /// Create AttendanceModel from Firestore document
  factory AttendanceModel.fromMap(Map<String, dynamic> map) {
    // Parse timestamp
    final timestampRaw = map['timestamp'];
    DateTime timestamp;
    if (timestampRaw is Timestamp) {
      timestamp = timestampRaw.toDate();
    } else if (timestampRaw is DateTime) {
      timestamp = timestampRaw;
    } else {
      timestamp = DateTime.now();
    }

    return AttendanceModel(
      recordId: map['recordId'] as String? ?? '',
      sessionId: map['sessionId'] as String? ?? '',
      courseId: map['courseId'] as String? ?? '',
      studentId: map['studentId'] as String? ?? '',
      studentUid: map['studentUid'] as String? ?? '',
      studentName: map['studentName'] as String? ?? '',
      qrVerified: map['qrVerified'] as bool? ?? false,
      faceVerified: map['faceVerified'] as bool? ?? false,
      confidenceScore: (map['confidenceScore'] as num?)?.toDouble() ?? 0.0,
      timestamp: timestamp,
      status: map['status'] as String? ?? 'pending',
    );
  }

  /// Convert AttendanceModel to Firestore-compatible map
  Map<String, dynamic> toMap() {
    return {
      'recordId': recordId,
      'sessionId': sessionId,
      'courseId': courseId,
      'studentId': studentId,
      'studentUid': studentUid,
      'studentName': studentName,
      'qrVerified': qrVerified,
      'faceVerified': faceVerified,
      'confidenceScore': confidenceScore,
      'timestamp': Timestamp.fromDate(timestamp),
      'status': status,
    };
  }

  /// Create a copy with modified fields
  AttendanceModel copyWith({
    String? recordId,
    String? sessionId,
    String? courseId,
    String? studentId,
    String? studentUid,
    String? studentName,
    bool? qrVerified,
    bool? faceVerified,
    double? confidenceScore,
    DateTime? timestamp,
    String? status,
  }) {
    return AttendanceModel(
      recordId: recordId ?? this.recordId,
      sessionId: sessionId ?? this.sessionId,
      courseId: courseId ?? this.courseId,
      studentId: studentId ?? this.studentId,
      studentUid: studentUid ?? this.studentUid,
      studentName: studentName ?? this.studentName,
      qrVerified: qrVerified ?? this.qrVerified,
      faceVerified: faceVerified ?? this.faceVerified,
      confidenceScore: confidenceScore ?? this.confidenceScore,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
    );
  }

  @override
  String toString() {
    return 'AttendanceModel(recordId: $recordId, sessionId: $sessionId, '
        'courseId: $courseId, studentId: $studentId, '
        'studentName: $studentName, qrVerified: $qrVerified, '
        'faceVerified: $faceVerified, '
        'confidenceScore: $confidencePercentage, '
        'status: $status, timestamp: $timestamp)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AttendanceModel && other.recordId == recordId;
  }

  @override
  int get hashCode => recordId.hashCode;
}
