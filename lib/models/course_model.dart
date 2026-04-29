import 'package:cloud_firestore/cloud_firestore.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Course Model
/// Represents a university course managed by a doctor.
/// ═══════════════════════════════════════════════════════════════════════

class CourseModel {
  final String courseId;
  final String courseName;
  final String courseCode; // e.g., "CS201"
  final String doctorId; // Doctor's Firebase Auth UID
  final String doctorName;
  final List<String> studentIds; // Enrolled student university IDs
  final String? description;
  final DateTime createdAt;

  const CourseModel({
    required this.courseId,
    required this.courseName,
    required this.courseCode,
    required this.doctorId,
    required this.doctorName,
    this.studentIds = const [],
    this.description,
    required this.createdAt,
  });

  /// Number of enrolled students
  int get studentCount => studentIds.length;

  /// Check if a student is enrolled in this course
  bool isStudentEnrolled(String studentId) {
    return studentIds.contains(studentId);
  }

  /// Create CourseModel from Firestore document
  factory CourseModel.fromMap(Map<String, dynamic> map) {
    // Parse studentIds
    final rawStudentIds = map['studentIds'] as List<dynamic>? ?? [];
    final studentIds = rawStudentIds.map((id) => id as String).toList();

    // Parse createdAt
    final createdAtRaw = map['createdAt'];
    DateTime createdAt;
    if (createdAtRaw is Timestamp) {
      createdAt = createdAtRaw.toDate();
    } else if (createdAtRaw is DateTime) {
      createdAt = createdAtRaw;
    } else {
      createdAt = DateTime.now();
    }

    return CourseModel(
      courseId: map['courseId'] as String? ?? '',
      courseName: map['courseName'] as String? ?? '',
      courseCode: map['courseCode'] as String? ?? '',
      doctorId: map['doctorId'] as String? ?? '',
      doctorName: map['doctorName'] as String? ?? '',
      studentIds: studentIds,
      description: map['description'] as String?,
      createdAt: createdAt,
    );
  }

  /// Convert CourseModel to Firestore-compatible map
  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId,
      'courseName': courseName,
      'courseCode': courseCode,
      'doctorId': doctorId,
      'doctorName': doctorName,
      'studentIds': studentIds,
      'description': description,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Create a copy with modified fields
  CourseModel copyWith({
    String? courseId,
    String? courseName,
    String? courseCode,
    String? doctorId,
    String? doctorName,
    List<String>? studentIds,
    String? description,
    DateTime? createdAt,
  }) {
    return CourseModel(
      courseId: courseId ?? this.courseId,
      courseName: courseName ?? this.courseName,
      courseCode: courseCode ?? this.courseCode,
      doctorId: doctorId ?? this.doctorId,
      doctorName: doctorName ?? this.doctorName,
      studentIds: studentIds ?? this.studentIds,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'CourseModel(courseId: $courseId, courseName: $courseName, '
        'courseCode: $courseCode, doctorId: $doctorId, '
        'doctorName: $doctorName, studentCount: $studentCount, '
        'createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CourseModel && other.courseId == courseId;
  }

  @override
  int get hashCode => courseId.hashCode;
}
