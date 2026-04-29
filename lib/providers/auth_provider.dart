import 'package:flutter/foundation.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Authentication Provider
/// Manages auth state using the Provider pattern (ChangeNotifier).
/// ═══════════════════════════════════════════════════════════════════════

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;

  // ─── Getters ───────────────────────────────────────────────

  /// The currently authenticated user model.
  UserModel? get currentUser => _currentUser;

  /// Whether an async operation is in progress.
  bool get isLoading => _isLoading;

  /// The last error message, if any.
  String? get error => _error;

  /// Whether a user is currently logged in.
  bool get isLoggedIn => _currentUser != null;

  /// Whether the current user is a student.
  bool get isStudent => _currentUser?.isStudent ?? false;

  /// Whether the current user is a doctor.
  bool get isDoctor => _currentUser?.isDoctor ?? false;

  /// Whether the current user has completed face registration.
  bool get isFaceRegistered => _currentUser?.isRegistered ?? false;

  // ─── Initialize ────────────────────────────────────────────

  /// Check if a user is already signed in and load their data.
  /// Call this on app startup.
  Future<void> initialize() async {
    try {
      _setLoading(true);
      _clearError();

      _currentUser = await _authService.getCurrentUser();

      if (_currentUser != null) {
        debugPrint(
          'AuthProvider: Initialized with user ${_currentUser!.uid} '
          '(${_currentUser!.role})',
        );
      } else {
        debugPrint('AuthProvider: No user signed in');
      }
    } catch (e) {
      debugPrint('AuthProvider: Initialize error - $e');
      _currentUser = null;
    } finally {
      _setLoading(false);
    }
  }

  /// Sync the Firebase Auth SDK language with the app's current locale.
  /// Call whenever the user switches language.
  void updateLanguageCode(String languageCode) {
    _authService.setLanguageCode(languageCode);
  }

  // ─── Sign Up ───────────────────────────────────────────────

  /// Create a new user account.
  Future<bool> signUp({
    required String email,
    required String password,
    required String name,
    required String role,
    String? studentId,
    String? department,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      _currentUser = await _authService.signUp(
        email: email,
        password: password,
        name: name,
        role: role,
        studentId: studentId,
        department: department,
      );

      debugPrint('AuthProvider: Sign up successful');
      return true;
    } catch (e) {
      _setError(_extractErrorMessage(e));
      debugPrint('AuthProvider: Sign up failed - $_error');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Sign In ───────────────────────────────────────────────

  /// Sign in with email and password.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      _currentUser = await _authService.signIn(
        email: email,
        password: password,
      );

      debugPrint('AuthProvider: Sign in successful');
      return true;
    } catch (e) {
      _setError(_extractErrorMessage(e));
      debugPrint('AuthProvider: Sign in failed - $_error');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Sign Out ──────────────────────────────────────────────

  /// Sign out the current user and clear state.
  Future<void> signOut() async {
    try {
      _setLoading(true);
      _clearError();

      await _authService.signOut();
      _currentUser = null;

      debugPrint('AuthProvider: Sign out successful');
    } catch (e) {
      _setError(_extractErrorMessage(e));
      debugPrint('AuthProvider: Sign out failed - $_error');
    } finally {
      _setLoading(false);
    }
  }

  // ─── Refresh User ─────────────────────────────────────────

  /// Refresh the current user's data from Firestore.
  /// Useful after face registration or profile updates.
  Future<void> refreshUser() async {
    try {
      if (_currentUser == null) return;

      final updatedUser = await _authService.getCurrentUser();
      if (updatedUser != null) {
        _currentUser = updatedUser;
        notifyListeners();
        debugPrint('AuthProvider: User data refreshed');
      }
    } catch (e) {
      debugPrint('AuthProvider: Refresh user error - $e');
    }
  }

  // ─── Password Reset ───────────────────────────────────────

  /// Send a password reset email.
  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      _clearError();

      await _authService.resetPassword(email);

      debugPrint('AuthProvider: Password reset email sent');
      return true;
    } catch (e) {
      _setError(_extractErrorMessage(e));
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ─── Update Current User ──────────────────────────────────

  /// Update the locally cached user model.
  /// Does NOT write to Firestore — use FirestoreService for that.
  void updateCurrentUser(UserModel user) {
    _currentUser = user;
    notifyListeners();
  }

  // ─── Clear Error ──────────────────────────────────────────

  /// Clear the current error message.
  void clearError() {
    _clearError();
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
    // Don't notify here — callers will notify after setting state
  }

  /// Extract a clean translation key from an exception.
  ///
  /// Exceptions from [AuthService] are always thrown as
  /// `Exception('someTranslationKey')`, so after stripping the
  /// `"Exception: "` prefix we get a key that the UI can pass to
  /// `context.tr()`.  If anything unexpected slips through, we
  /// fall back to the generic `'unknownError'` key.
  String _extractErrorMessage(Object error) {
    String message = error.toString();

    // Strip the leading "Exception: " prefix added by Dart
    if (message.startsWith('Exception: ')) {
      message = message.substring(11);
    }

    // If the message looks like a clean translation key (no spaces,
    // no special characters that would indicate a raw Firebase message)
    // return it directly.  Otherwise fall back to 'unknownError'.
    if (RegExp(r'^[a-zA-Z_]+$').hasMatch(message)) {
      return message;
    }

    debugPrint('AuthProvider: Raw error text detected, using unknownError: $message');
    return 'unknownError';
  }
}
