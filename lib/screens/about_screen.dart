import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// About Screen
/// Displays general information about the graduation project app
/// and the team members. Supports English and Turkish dynamically.
/// ═══════════════════════════════════════════════════════════════════════

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final isTr = lang == 'tr';

    // ── Translations ──
    final appBarTitle = isTr ? 'Uygulama Hakkında' : 'About App';
    final appTitle = isTr ? 'Akıllı Yoklama Sistemi' : 'Smart Attendance System';
    final appDescription = isTr
        ? 'Bu uygulama, öğrenci yoklama sürecini otomatikleştirmeyi '
          'amaçlayan bir mezuniyet projesidir. Sistem, en yüksek doğruluk '
          've güvenilirliği sağlamak için QR Kodu tarama ve Yüz Tanıma '
          '(Facial Recognition) teknolojisine dayanmaktadır.'
        : 'This application is a graduation project aimed at automating '
          'the student attendance process. The system relies on QR Code '
          'scanning and Facial Recognition technology to ensure the highest '
          'levels of accuracy and reliability.';
    final teamHeading = isTr ? 'Takım Üyeleri:' : 'Team Members:';
    final idPrefix = isTr ? 'Öğrenci Numarası: ' : 'Student ID: ';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(
                AppConstants.borderRadiusMd,
              ),
              border: Border.all(color: AppColors.border),
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: AppColors.textPrimary,
              size: 20,
            ),
          ),
        ),
        title: Text(appBarTitle),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(AppConstants.paddingLg),
        child: Column(
          children: [
            const SizedBox(height: 16),

            // ── App Icon ──
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.how_to_reg_rounded,
                size: 56,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 24),

            // ── App Title ──
            Text(
              appTitle,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),

            // ── App Description ──
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingMd),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(
                  AppConstants.borderRadiusMd,
                ),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                appDescription,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),

            // ── Team Members Heading ──
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                teamHeading,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            const SizedBox(height: 12),

            // ── Team Member Cards ──
            _buildTeamMemberCard(
              context,
              name: 'Youssef Ragab',
              studentId: '2010205552',
              idPrefix: idPrefix,
            ),
            const SizedBox(height: 8),
            _buildTeamMemberCard(
              context,
              name: 'Ghufran Alkaddour',
              studentId: '2010205525',
              idPrefix: idPrefix,
            ),
            const SizedBox(height: 8),
            _buildTeamMemberCard(
              context,
              name: 'Aicha Sabsabi',
              studentId: '2010205630',
              idPrefix: idPrefix,
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  /// Builds a reusable card for a team member with a CircleAvatar,
  /// the member's name, and their student ID.
  Widget _buildTeamMemberCard(
    BuildContext context, {
    required String name,
    required String studentId,
    required String idPrefix,
  }) {
    // Use first letter of name for avatar
    final initials = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
        side: const BorderSide(color: AppColors.border),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingMd,
          vertical: 4,
        ),
        leading: CircleAvatar(
          backgroundColor: AppColors.primary.withValues(alpha: 0.15),
          child: Text(
            initials,
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
        ),
        title: Text(
          name,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
        subtitle: Text(
          '$idPrefix$studentId',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
              ),
        ),
      ),
    );
  }
}
