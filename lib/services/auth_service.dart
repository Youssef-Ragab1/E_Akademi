import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/user_model.dart';
import 'firestore_service.dart';

/// Firebase Auth language codes for supported app languages.
const _firebaseLanguageMap = {
  'en': 'en',
  'tr': 'tr',
};

/// ═══════════════════════════════════════════════════════════════════════
/// Authentication Service
/// Handles Firebase Auth operations and user document creation.
/// ═══════════════════════════════════════════════════════════════════════

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestoreService = FirestoreService();

  // ─── University Email Regex Patterns ──────────────────────

  /// Student: only digits before '@', domain must be ogrenci.karabuk.edu.tr
  static final RegExp _studentEmailRegex =
      RegExp(r'^[0-9]+@ogrenci\.karabuk\.edu\.tr$', caseSensitive: false);

  /// Doctor: only alphabetic chars (and optionally dots) before '@',
  /// domain must be karabuk.edu.tr (without the "ogrenci" sub-domain)
  static final RegExp _doctorEmailRegex =
      RegExp(r'^[a-zA-Z.]+@karabuk\.edu\.tr$', caseSensitive: false);

  /// Validate the email against the role-specific university format.
  /// Returns `null` if valid, or the translation key for the error.
  static String? validateUniversityEmail(String email, String role) {
    final trimmed = email.trim().toLowerCase();
    if (role == 'student') {
      if (!_studentEmailRegex.hasMatch(trimmed)) {
        return 'invalidUniversityEmail';
      }
    } else if (role == 'doctor') {
      if (!_doctorEmailRegex.hasMatch(trimmed)) {
        return 'invalidUniversityEmail';
      }
    }
    return null; // valid
  }

  /// Stream of authentication state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Get the current Firebase Auth user
  User? get currentFirebaseUser => _auth.currentUser;

  /// Whether a user is currently signed in
  bool get isSignedIn => _auth.currentUser != null;

  /// Update Firebase Auth language code so that any SDK-level messages
  /// (e.g. email verification templates) use the correct language.
  /// This does NOT affect our own error mapping, but prevents Firebase
  /// from falling back to the device locale (which may be Arabic).
  void setLanguageCode(String appLanguageCode) {
    final fbCode = _firebaseLanguageMap[appLanguageCode] ?? 'en';
    _auth.setLanguageCode(fbCode);
    debugPrint('AuthService: Firebase Auth language set to $fbCode');
  }

  // ─── Sign Up ───────────────────────────────────────────────

  /// Create a new user account and Firestore document.
  ///
  /// For students: [studentId] is required.
  /// For doctors: [department] is required.
  /// Students start with [isRegistered] = false (need face registration).
  /// Doctors start with [isRegistered] = true (no face needed).
  Future<UserModel> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
    String? studentId,
    String? department,
  }) async {
    try {
      // Validate role-specific fields
      if (role == 'student' && (studentId == null || studentId.isEmpty)) {
        throw Exception('studentIdRequired');
      }
      if (role == 'doctor' && (department == null || department.isEmpty)) {
        throw Exception('departmentRequired');
      }

      // Validate university email format
      final emailError = validateUniversityEmail(email, role);
      if (emailError != null) {
        throw Exception(emailError);
      }

      // Create Firebase Auth user
      final UserCredential credential =
          await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('accountCreationFailed');
      }

      // Update display name
      await firebaseUser.updateDisplayName(name);

      // Create UserModel
      final UserModel userModel = UserModel(
        uid: firebaseUser.uid,
        email: email.trim(),
        name: name.trim(),
        role: role,
        studentId: role == 'student' ? studentId?.trim() : null,
        department: role == 'doctor' ? department?.trim() : null,
        faceEmbeddings: const [],
        faceImageUrls: const [],
        isRegistered: role == 'doctor', // Doctors don't need face registration
        createdAt: DateTime.now(),
      );

      // Create Firestore document
      await _firestoreService.createUser(userModel);

      debugPrint('AuthService: User signed up successfully - ${userModel.uid}');
      return userModel;
    } on FirebaseAuthException catch (e) {
      debugPrint('AuthService: Sign up error - ${e.code}: ${e.message}');
      throw Exception(_getAuthErrorKey(e.code));
    } on FirebaseException catch (e) {
      debugPrint('AuthService: Sign up Firebase error - ${e.code}: ${e.message}');
      throw Exception(_getAuthErrorKey(e.code));
    } on PlatformException catch (e) {
      debugPrint('AuthService: Sign up Platform error - ${e.code}: ${e.message}');
      throw Exception(_getAuthErrorKey(e.code));
    } catch (e) {
      debugPrint('AuthService: Sign up error - $e');
      throw Exception('unknownError');
    }
  }

  // ─── Sign In ───────────────────────────────────────────────

  /// Sign in with email and password, then fetch user data from Firestore.
  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    try {
      // Authenticate with Firebase
      final UserCredential credential =
          await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final User? firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw Exception('signInFailed');
      }

      // Fetch user document from Firestore
      final UserModel? userModel =
          await _firestoreService.getUser(firebaseUser.uid);

      if (userModel == null) {
        // User exists in Auth but not in Firestore — edge case
        await _auth.signOut();
        throw Exception('userDataNotFound');
      }

      debugPrint('AuthService: User signed in successfully - ${userModel.uid}');
      return userModel;
    } on FirebaseAuthException catch (e) {
      debugPrint('AuthService: Sign in error - ${e.code}: ${e.message}');
      throw Exception(_getAuthErrorKey(e.code));
    } on FirebaseException catch (e) {
      debugPrint('AuthService: Sign in Firebase error - ${e.code}: ${e.message}');
      throw Exception(_getAuthErrorKey(e.code));
    } on PlatformException catch (e) {
      debugPrint('AuthService: Sign in Platform error - ${e.code}: ${e.message}');
      throw Exception(_getAuthErrorKey(e.code));
    } catch (e) {
      debugPrint('AuthService: Sign in error - $e');
      throw Exception('unknownError');
    }
  }

  // ─── Sign Out ──────────────────────────────────────────────

  /// Sign out the current user.
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      debugPrint('AuthService: User signed out');
    } catch (e) {
      debugPrint('AuthService: Sign out error - $e');
      rethrow;
    }
  }

  // ─── Get Current User ─────────────────────────────────────

  /// Get the currently signed-in user's data from Firestore.
  /// Returns null if no user is signed in or document not found.
  Future<UserModel?> getCurrentUser() async {
    try {
      final User? firebaseUser = _auth.currentUser;
      if (firebaseUser == null) return null;

      final UserModel? userModel =
          await _firestoreService.getUser(firebaseUser.uid);

      return userModel;
    } catch (e) {
      debugPrint('AuthService: Get current user error - $e');
      return null;
    }
  }

  // ─── Password Reset ───────────────────────────────────────

  /// Send a password reset email.
  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      debugPrint('AuthService: Password reset email sent to $email');
    } on FirebaseAuthException catch (e) {
      debugPrint('AuthService: Password reset error - ${e.code}');
      throw Exception(_getAuthErrorKey(e.code));
    } on FirebaseException catch (e) {
      debugPrint('AuthService: Password reset Firebase error - ${e.code}');
      throw Exception(_getAuthErrorKey(e.code));
    } on PlatformException catch (e) {
      debugPrint('AuthService: Password reset Platform error - ${e.code}');
      throw Exception(_getAuthErrorKey(e.code));
    } catch (e) {
      debugPrint('AuthService: Password reset error - $e');
      throw Exception('unknownError');
    }
  }

  // ─── Error Key Mapping ────────────────────────────────────

  /// Convert Firebase Auth error codes to translation keys.
  /// The UI layer will use context.tr() to display the localized message.
  ///
  /// Covers both legacy and modern Firebase Auth error codes so that
  /// no raw / Arabic error text ever leaks to the user.
  String _getAuthErrorKey(String code) {
    switch (code) {
      // ── Registration errors ──
      case 'email-already-in-use':
        return 'emailInUse';
      case 'invalid-email':
        return 'invalidEmail';
      case 'operation-not-allowed':
        return 'operationNotAllowed';
      case 'weak-password':
        return 'weakPassword';

      // ── Sign-in errors ──
      case 'user-disabled':
        return 'userDisabled';
      case 'user-not-found':
        return 'userNotFound';
      case 'wrong-password':
        return 'wrongPassword';
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':   // newer Firebase SDK code
        return 'invalidCredential';

      // ── Rate-limiting & network ──
      case 'too-many-requests':
        return 'tooManyRequests';
      case 'network-request-failed':
        return 'networkError';

      // ── Misc / platform-level ──
      case 'channel-error':               // platform channel issue
      case 'unknown':
        return 'unknownError';

      default:
        debugPrint('AuthService: Unmapped Firebase error code: $code');
        return 'unknownError';
    }
  }
}
