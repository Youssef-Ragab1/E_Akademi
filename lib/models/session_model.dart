import 'package:cloud_firestore/cloud_firestore.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Session Model
/// Represents an attendance session created by a doctor for a course.
/// ═══════════════════════════════════════════════════════════════════════

class SessionModel {
  final String sessionId;
  final String courseId;
  final String courseName;
  final String doctorId;
  final String qrSecret; // Secret key for dynamic QR generation
  final bool isActive; // True while session is open
  final DateTime startTime;
  final DateTime? endTime; // Null until session is closed
  final int attendeeCount; // Number of verified attendees

  const SessionModel({
    required this.sessionId,
    required this.courseId,
    required this.courseName,
    required this.doctorId,
    required this.qrSecret,
    this.isActive = true,
    required this.startTime,
    this.endTime,
    this.attendeeCount = 0,
  });

  /// Duration of the session (null if still active)
  Duration? get duration {
    if (endTime == null) return null;
    return endTime!.difference(startTime);
  }

  /// Formatted duration string (e.g., "1h 30m")
  String get durationString {
    final d = duration;
    if (d == null) return 'inProgress'; // Translation key
    final hours = d.inHours;
    final minutes = d.inMinutes.remainder(60);
    if (hours > 0) {
      return '${hours}h ${minutes}m';
    }
    return '${minutes}m';
  }

  /// Create SessionModel from Firestore document
  factory SessionModel.fromMap(Map<String, dynamic> map) {
    // Parse startTime
    final startTimeRaw = map['startTime'];
    DateTime startTime;
    if (startTimeRaw is Timestamp) {
      startTime = startTimeRaw.toDate();
    } else if (startTimeRaw is DateTime) {
      startTime = startTimeRaw;
    } else {
      startTime = DateTime.now();
    }

    // Parse endTime (nullable)
    DateTime? endTime;
    final endTimeRaw = map['endTime'];
    if (endTimeRaw is Timestamp) {
      endTime = endTimeRaw.toDate();
    } else if (endTimeRaw is DateTime) {
      endTime = endTimeRaw;
    }

    return SessionModel(
      sessionId: map['sessionId'] as String? ?? '',
      courseId: map['courseId'] as String? ?? '',
      courseName: map['courseName'] as String? ?? '',
      doctorId: map['doctorId'] as String? ?? '',
      qrSecret: map['qrSecret'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? false,
      startTime: startTime,
      endTime: endTime,
      attendeeCount: (map['attendeeCount'] as num?)?.toInt() ?? 0,
    );
  }

  /// Convert SessionModel to Firestore-compatible map
  Map<String, dynamic> toMap() {
    return {
      'sessionId': sessionId,
      'courseId': courseId,
      'courseName': courseName,
      'doctorId': doctorId,
      'qrSecret': qrSecret,
      'isActive': isActive,
      'startTime': Timestamp.fromDate(startTime),
      'endTime': endTime != null ? Timestamp.fromDate(endTime!) : null,
      'attendeeCount': attendeeCount,
    };
  }

  /// Create a copy with modified fields
  SessionModel copyWith({
    String? sessionId,
    String? courseId,
    String? courseName,
    String? doctorId,
    String? qrSecret,
    bool? isActive,
    DateTime? startTime,
    DateTime? endTime,
    int? attendeeCount,
  }) {
    return SessionModel(
      sessionId: sessionId ?? this.sessionId,
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      doctorId: doctorId ?? this.doctorId,
      qrSecret: qrSecret ?? this.qrSecret,
      isActive: isActive ?? this.isActive,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      attendeeCount: attendeeCount ?? this.attendeeCount,
    );
  }

  @override
  String toString() {
    return 'SessionModel(sessionId: $sessionId, courseId: $courseId, '
        'courseName: $courseName, doctorId: $doctorId, '
        'isActive: $isActive, startTime: $startTime, '
        'endTime: $endTime, attendeeCount: $attendeeCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SessionModel && other.sessionId == sessionId;
  }

  @override
  int get hashCode => sessionId.hashCode;
}
