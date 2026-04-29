import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/session_model.dart';
import '../models/attendance_model.dart';
import '../services/firestore_service.dart';
import '../services/qr_service.dart';
import '../utils/constants.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Session Provider
/// Manages session state including active session, QR generation timer,
/// and live attendance tracking using the Provider pattern.
/// ═══════════════════════════════════════════════════════════════════════

class SessionProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final QrService _qrService = QrService();
  final Uuid _uuid = const Uuid();

  // ─── State ───────────────────────────────────────────────
  SessionModel? _activeSession;
  String? _currentQrData;
  List<AttendanceModel> _liveAttendance = [];
  bool _isLoading = false;
  String? _error;

  // ─── Timers & Subscriptions ──────────────────────────────
  Timer? _qrTimer;
  StreamSubscription? _attendanceSubscription;
  StreamSubscription? _sessionSubscription;

  // ─── Getters ─────────────────────────────────────────────

  /// The currently active session (null if none).
  SessionModel? get activeSession => _activeSession;

  /// The current QR data string (changes every 5 seconds).
  String? get currentQrData => _currentQrData;

  /// Live attendance records for the active session.
  List<AttendanceModel> get liveAttendance => _liveAttendance;

  /// Number of attendees in the current session.
  int get attendeeCount => _liveAttendance
      .where((a) => a.status == AppConstants.statusPresent)
      .length;

  /// Whether an async operation is in progress.
  bool get isLoading => _isLoading;

  /// The last error message, if any.
  String? get error => _error;

  /// Whether a session is currently active.
  bool get hasActiveSession => _activeSession != null;

  // ═══════════════════════════════════════════════════════════
  // START SESSION (Doctor)
  // ═══════════════════════════════════════════════════════════

  /// Create and start a new attendance session.
  ///
  /// Generates a unique session ID + QR secret, creates the Firestore
  /// document, and starts the 5-second QR refresh timer.
  Future<bool> startSession({
    required String courseId,
    required String courseName,
    required String doctorId,
  }) async {
    try {
      _setLoading(true);
      _clearError();

      // Check for existing active session
      final existing = await _firestoreService.getActiveSession(courseId);
      if (existing != null) {
        // Resume existing session
        _activeSession = existing;
        _startQrTimer();
        _listenToAttendance(existing.sessionId);
        _listenToSession(existing.sessionId);
        _setLoading(false);
        debugPrint('SessionProvider: Resumed existing session ${existing.sessionId}');
        return true;
      }

      // Create new session
      final sessionId = _uuid.v4();
      final qrSecret = _uuid.v4();

      final session = SessionModel(
        sessionId: sessionId,
        courseId: courseId,
        courseName: courseName,
        doctorId: doctorId,
        qrSecret: qrSecret,
        isActive: true,
        startTime: DateTime.now(),
      );

      await _firestoreService.createSession(session);

      _activeSession = session;
      _startQrTimer();
      _listenToAttendance(sessionId);
      _listenToSession(sessionId);

      debugPrint('SessionProvider: Session started - $sessionId');
      return true;
    } catch (e) {
      _setError('sessionStartFailed');
      debugPrint('SessionProvider: Start session error - $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ═══════════════════════════════════════════════════════════
  // END SESSION (Doctor)
  // ═══════════════════════════════════════════════════════════

  /// End the active session.
  ///
  /// Sets isActive to false, records endTime, cancels QR timer,
  /// and stops attendance listening.
  Future<bool> endSession() async {
    if (_activeSession == null) return false;

    try {
      _setLoading(true);
      _clearError();

      await _firestoreService.endSession(_activeSession!.sessionId);

      _stopQrTimer();
      _attendanceSubscription?.cancel();
      _sessionSubscription?.cancel();

      _activeSession = null;
      _currentQrData = null;
      _liveAttendance = [];

      notifyListeners();

      debugPrint('SessionProvider: Session ended');
      return true;
    } catch (e) {
      _setError('endSessionFailed');
      debugPrint('SessionProvider: End session error - $e');
      return false;
    } finally {
      _setLoading(false);
    }
  }

  // ═══════════════════════════════════════════════════════════
  // QR CODE MANAGEMENT
  // ═══════════════════════════════════════════════════════════

  /// Start the QR refresh timer (generates new QR every 5 seconds).
  void _startQrTimer() {
    // Generate immediately
    _refreshQr();

    // Then refresh every 5 seconds
    _qrTimer?.cancel();
    _qrTimer = Timer.periodic(
      const Duration(seconds: AppConstants.qrRefreshIntervalSeconds),
      (_) => _refreshQr(),
    );

    debugPrint('SessionProvider: QR timer started (${AppConstants.qrRefreshIntervalSeconds}s interval)');
  }

  /// Stop the QR refresh timer.
  void _stopQrTimer() {
    _qrTimer?.cancel();
    _qrTimer = null;
    debugPrint('SessionProvider: QR timer stopped');
  }

  /// Generate fresh QR data using the current timeSlot.
  void _refreshQr() {
    if (_activeSession == null) return;

    _currentQrData = _qrService.generateQrData(
      sessionId: _activeSession!.sessionId,
      courseId: _activeSession!.courseId,
      qrSecret: _activeSession!.qrSecret,
    );

    notifyListeners();
  }

  // ═══════════════════════════════════════════════════════════
  // LIVE ATTENDANCE TRACKING
  // ═══════════════════════════════════════════════════════════

  /// Listen to real-time attendance updates for the active session.
  void _listenToAttendance(String sessionId) {
    _attendanceSubscription?.cancel();

    _attendanceSubscription = _firestoreService
        .sessionAttendanceStream(sessionId)
        .listen(
      (records) {
        _liveAttendance = records;
        notifyListeners();
        debugPrint(
          'SessionProvider: Live attendance updated '
          '(${records.length} records)',
        );
      },
      onError: (error) {
        debugPrint('SessionProvider: Attendance stream error - $error');
      },
    );
  }

  /// Listen to session changes (in case doctor ends from another device).
  void _listenToSession(String sessionId) {
    _sessionSubscription?.cancel();

    _sessionSubscription = _firestoreService
        .sessionStream(sessionId)
        .listen(
      (session) {
        if (session != null) {
          _activeSession = session;

          // If session was ended externally, clean up
          if (!session.isActive) {
            _stopQrTimer();
            _attendanceSubscription?.cancel();
            _activeSession = null;
            _currentQrData = null;
            debugPrint('SessionProvider: Session ended externally');
          }

          notifyListeners();
        }
      },
      onError: (error) {
        debugPrint('SessionProvider: Session stream error - $error');
      },
    );
  }

  // ═══════════════════════════════════════════════════════════
  // SESSION HISTORY (for course detail screens)
  // ═══════════════════════════════════════════════════════════

  /// Get all sessions for a course (not real-time, one-time fetch).
  Future<List<SessionModel>> getCourseSessions(String courseId) async {
    try {
      return await _firestoreService.getCourseSessions(courseId);
    } catch (e) {
      debugPrint('SessionProvider: Get course sessions error - $e');
      return [];
    }
  }

  /// Get attendance records for a specific session.
  Future<List<AttendanceModel>> getSessionAttendance(
    String sessionId,
  ) async {
    try {
      return await _firestoreService.getSessionAttendance(sessionId);
    } catch (e) {
      debugPrint('SessionProvider: Get session attendance error - $e');
      return [];
    }
  }

  // ═══════════════════════════════════════════════════════════
  // CLEANUP
  // ═══════════════════════════════════════════════════════════

  /// Clear the current error.
  void clearError() {
    _clearError();
  }

  @override
  void dispose() {
    _qrTimer?.cancel();
    _attendanceSubscription?.cancel();
    _sessionSubscription?.cancel();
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
