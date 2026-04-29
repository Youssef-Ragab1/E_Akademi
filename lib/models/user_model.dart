import 'package:cloud_firestore/cloud_firestore.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// User Model
/// Represents a student or doctor in the Smart Attendance System.
/// ═══════════════════════════════════════════════════════════════════════

class UserModel {
  final String uid;
  final String email;
  final String name;
  final String role; // 'student' or 'doctor'
  final String? studentId; // University ID (students only)
  final String? department; // Department (doctors only)
  final List<List<double>> faceEmbeddings; // Reference face vectors (max 30)
  final List<String> faceImageUrls; // Firebase Storage URLs
  final bool isRegistered; // Face registration completed
  final DateTime createdAt;

  const UserModel({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.studentId,
    this.department,
    this.faceEmbeddings = const [],
    this.faceImageUrls = const [],
    this.isRegistered = false,
    required this.createdAt,
  });

  /// Whether this user is a student
  bool get isStudent => role == 'student';

  /// Whether this user is a doctor
  bool get isDoctor => role == 'doctor';

  /// Number of registered face embeddings
  int get faceCount => faceEmbeddings.length;

  /// Whether face registration limit is reached (max 30)
  bool get isFaceLimitReached => faceEmbeddings.length >= 30;

  /// Create UserModel from Firestore document
  factory UserModel.fromMap(Map<String, dynamic> map) {
    // Parse faceEmbeddings: stored as Map<String, List<double>> in Firestore
    final List<List<double>> faceEmbeddings;
    final rawEmbeddings = map['faceEmbeddings'];
    if (rawEmbeddings is Map) {
      // Map format: {"0": [0.1, ...], "1": [0.2, ...]}
      final sorted = rawEmbeddings.entries.toList()
        ..sort((a, b) => int.parse(a.key.toString())
            .compareTo(int.parse(b.key.toString())));
      faceEmbeddings = sorted.map((entry) {
        final list = entry.value as List<dynamic>;
        return list.map((v) => (v as num).toDouble()).toList();
      }).toList();
    } else if (rawEmbeddings is List) {
      // Legacy array format (in case old data exists)
      faceEmbeddings = (rawEmbeddings).map((embedding) {
        final list = embedding as List<dynamic>;
        return list.map((v) => (v as num).toDouble()).toList();
      }).toList();
    } else {
      faceEmbeddings = [];
    }

    // Parse faceImageUrls
    final rawUrls = map['faceImageUrls'] as List<dynamic>? ?? [];
    final faceImageUrls = rawUrls.map((url) => url as String).toList();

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

    return UserModel(
      uid: map['uid'] as String? ?? '',
      email: map['email'] as String? ?? '',
      name: map['name'] as String? ?? '',
      role: map['role'] as String? ?? 'student',
      studentId: map['studentId'] as String?,
      department: map['department'] as String?,
      faceEmbeddings: faceEmbeddings,
      faceImageUrls: faceImageUrls,
      isRegistered: map['isRegistered'] as bool? ?? false,
      createdAt: createdAt,
    );
  }

  /// Convert UserModel to Firestore-compatible map
  Map<String, dynamic> toMap() {
    // Convert embeddings to Map to avoid Firestore nested array restriction
    final Map<String, List<double>> embeddingsMap = {};
    for (int i = 0; i < faceEmbeddings.length; i++) {
      embeddingsMap[i.toString()] = faceEmbeddings[i];
    }

    return {
      'uid': uid,
      'email': email,
      'name': name,
      'role': role,
      'studentId': studentId,
      'department': department,
      'faceEmbeddings': embeddingsMap,
      'faceImageUrls': faceImageUrls,
      'isRegistered': isRegistered,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Create a copy with modified fields
  UserModel copyWith({
    String? uid,
    String? email,
    String? name,
    String? role,
    String? studentId,
    String? department,
    List<List<double>>? faceEmbeddings,
    List<String>? faceImageUrls,
    bool? isRegistered,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      studentId: studentId ?? this.studentId,
      department: department ?? this.department,
      faceEmbeddings: faceEmbeddings ?? this.faceEmbeddings,
      faceImageUrls: faceImageUrls ?? this.faceImageUrls,
      isRegistered: isRegistered ?? this.isRegistered,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  String toString() {
    return 'UserModel(uid: $uid, email: $email, name: $name, role: $role, '
        'studentId: $studentId, department: $department, '
        'faceCount: $faceCount, isRegistered: $isRegistered, '
        'createdAt: $createdAt)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel && other.uid == uid;
  }

  @override
  int get hashCode => uid.hashCode;
}
