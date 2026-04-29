import 'package:flutter/material.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Smart Attendance System — 2026 Premium Design System
/// ═══════════════════════════════════════════════════════════════════════

// ─── Colors ──────────────────────────────────────────────────────────

class AppColors {
  AppColors._();

  // ── Backgrounds ────────────────────────────────────────────
  static const Color background = Color(0xFFFFFFFF);
  static const Color backgroundSecondary = Color(0xFFF9FAFB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color card = Color(0xFFFFFFFF);
  static const Color overlay = Color(0xCC000000); // 80% black

  // ── Primary (Navy Blue) ────────────────────────────────────
  static const Color primary = Color(0xFF1E3A5F);
  static const Color primaryLight = Color(0xFF2D5280);

  // ── Secondary (Brown) ──────────────────────────────────────
  static const Color secondary = Color(0xFF8B5E3C);
  static const Color tertiary = Color(0xFFA0724E);

  // ── Accent (Soft Yellow) ───────────────────────────────────
  static const Color accent = Color(0xFFFACC15);
  static const Color accentLight = Color(0xFFFDE68A);

  // ── Gradients ──────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF1E3A5F), Color(0xFF2D5280)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient primaryGradientHorizontal = LinearGradient(
    colors: [Color(0xFF1E3A5F), Color(0xFF2D5280)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient purpleGradient = LinearGradient(
    colors: [Color(0xFF1E3A5F), Color(0xFF2D5280)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient surfaceGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFF9FAFB)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Text ───────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // ── Status ─────────────────────────────────────────────────
  static const Color success = Color(0xFF16A34A);
  static const Color error = Color(0xFFDC2626);
  static const Color warning = Color(0xFFF59E0B);

  // ── Borders & Dividers ─────────────────────────────────────
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderSubtle = Color(0xFFF3F4F6);
  static const Color divider = Color(0xFFE5E7EB);

  // ── Glass effect ───────────────────────────────────────────
  static const Color glassOverlay = Color(0x08000000); // 3% black
  static const Color glassOverlayLight = Color(0x0D000000); // 5% black

  // ── Active session glow ────────────────────────────────────
  static const Color sessionGlow = Color(0x331E3A5F); // 20% navy
}

// ─── Dimensions ──────────────────────────────────────────────────────

class AppConstants {
  AppConstants._();

  // ── Padding ────────────────────────────────────────────────
  static const double paddingXs = 4.0;
  static const double paddingSm = 8.0;
  static const double paddingMd = 16.0;
  static const double paddingLg = 24.0;
  static const double paddingXl = 32.0;
  static const double paddingXxl = 48.0;

  // ── Border Radius ──────────────────────────────────────────
  static const double borderRadiusSm = 8.0;
  static const double borderRadiusMd = 12.0;
  static const double borderRadiusLg = 16.0;
  static const double borderRadiusXl = 20.0;
  static const double borderRadiusXxl = 24.0;
  static const double borderRadiusFull = 50.0;

  // ── Icon sizes ─────────────────────────────────────────────
  static const double iconSm = 16.0;
  static const double iconMd = 20.0;
  static const double iconLg = 24.0;
  static const double iconXl = 32.0;

  // ── Button heights ─────────────────────────────────────────
  static const double buttonHeight = 52.0;
  static const double buttonHeightLg = 56.0;

  // ── Animation Durations ────────────────────────────────────
  static const Duration animFast = Duration(milliseconds: 150);
  static const Duration animNormal = Duration(milliseconds: 300);
  static const Duration animSlow = Duration(milliseconds: 500);
  static const Duration animVerySlow = Duration(milliseconds: 800);
  static const Duration staggerDelay = Duration(milliseconds: 50);

  // ── Face Recognition ───────────────────────────────────────
  static const String modelPath = 'assets/models/mobilefacenet.tflite';
  static const int embeddingSize = 192;
  static const double minConfidenceScore = 0.80;
  static const int maxReferencePhotos = 30;

  // ── Face Registration (Multi-Photo) ────────────────────────
  static const int minRegistrationPhotos = 10;
  static const int targetRegistrationPhotos = 15;
  static const int maxRegistrationPhotos = 20;
  static const double registrationSimilarityThreshold = 0.65;

  // ── QR ─────────────────────────────────────────────────────
  static const int qrRefreshSeconds = 5;
  static const int qrRefreshIntervalSeconds = 5; // Alias for services
  static const int qrValidityWindow = 2; // Current + previous slot

  // ── Firestore Collections ──────────────────────────────────
  static const String usersCollection = 'users';
  static const String coursesCollection = 'courses';
  static const String sessionsCollection = 'sessions';
  static const String attendanceCollection = 'attendance';

  // ── Face Recognition aliases ───────────────────────────────
  static const int faceEmbeddingSize = embeddingSize;

  // ── App Info ───────────────────────────────────────────────
  static const String appNameAr = 'E_Akademi';

  // ── Status strings ─────────────────────────────────────────
  static const String statusPresent = 'present';
  static const String statusFailedFace = 'failed_face';
  static const String statusPending = 'pending';
}
