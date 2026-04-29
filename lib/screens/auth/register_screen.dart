import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../utils/constants.dart';
import '../../utils/translation_helper.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../screens/student/face_registration_screen.dart';
import '../../screens/doctor/doctor_home_screen.dart';
import '../../services/auth_service.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Register Screen — 2026 Premium Design
/// Clean minimal layout with role switcher, dynamic fields.
/// ═══════════════════════════════════════════════════════════════════════

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _departmentController = TextEditingController();

  String _selectedRole = 'student';
  bool _obscurePassword = true;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeOut),
    );
    _fadeController.forward();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _studentIdController.dispose();
    _departmentController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.signUp(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      role: _selectedRole,
      studentId: _selectedRole == 'student'
          ? _studentIdController.text.trim()
          : null,
      department: _selectedRole == 'doctor'
          ? _departmentController.text.trim()
          : null,
    );

    if (!mounted) return;

    if (success) {
      HapticFeedback.mediumImpact();
      Widget destination;
      if (_selectedRole == 'doctor') {
        destination = const DoctorHomeScreen();
      } else {
        destination = const FaceRegistrationScreen();
      }

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => destination),
        (route) => false,
      );
    } else {
      HapticFeedback.heavyImpact();
      final errorKey = authProvider.error ?? 'registerFailed';
      _showError(context.tr(errorKey));
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: AppColors.textPrimary),
        ),
        backgroundColor: AppColors.surface,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
        ),
        margin: const EdgeInsets.all(AppConstants.paddingMd),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingLg,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),

                  // Back button
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(
                          AppConstants.borderRadiusMd,
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppColors.textPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Title
                  Text(
                    context.tr('createNewAccount'),
                    style: Theme.of(context)
                        .textTheme
                        .displayMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('chooseRoleAndComplete'),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 32),

                  // Role switcher
                  _buildRoleSwitcher(),
                  const SizedBox(height: 28),

                  // Name
                  CustomTextField(
                    controller: _nameController,
                    labelText: context.tr('fullName'),
                    hintText: _selectedRole == 'student'
                        ? context.tr('studentNameHint')
                        : context.tr('doctorNameHint'),
                    prefixIcon: Icons.person_outline_rounded,
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return context.tr('enterName');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Email
                  CustomTextField(
                    controller: _emailController,
                    labelText: context.tr('email'),
                    hintText: _selectedRole == 'student'
                        ? context.tr('studentEmailHint')
                        : context.tr('doctorEmailHint'),
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return context.tr('enterEmail');
                      }
                      if (!v.contains('@')) {
                        return context.tr('enterValidEmail');
                      }
                      // Role-specific university email validation
                      final emailError =
                          AuthService.validateUniversityEmail(v, _selectedRole);
                      if (emailError != null) {
                        return context.tr(emailError);
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Password
                  CustomTextField(
                    controller: _passwordController,
                    labelText: context.tr('password'),
                    hintText: '••••••••',
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: _obscurePassword,
                    textDirection: TextDirection.ltr,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 20,
                        color: AppColors.textMuted,
                      ),
                      onPressed: () {
                        setState(
                          () => _obscurePassword = !_obscurePassword,
                        );
                      },
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) {
                        return context.tr('enterPassword');
                      }
                      if (v.length < 6) {
                        return context.tr('passwordMinLength');
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Role-specific field
                  AnimatedSwitcher(
                    duration: AppConstants.animNormal,
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SizeTransition(
                          sizeFactor: animation,
                          child: child,
                        ),
                      );
                    },
                    child: _selectedRole == 'student'
                        ? CustomTextField(
                            key: const ValueKey('student_id'),
                            controller: _studentIdController,
                            labelText: context.tr('studentId'),
                            hintText: context.tr('studentIdHint'),
                            prefixIcon: Icons.badge_outlined,
                            keyboardType: TextInputType.number,
                            textDirection: TextDirection.ltr,
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return context.tr('enterStudentId');
                              }
                              return null;
                            },
                          )
                        : CustomTextField(
                            key: const ValueKey('department'),
                            controller: _departmentController,
                            labelText: context.tr('department'),
                            hintText: context.tr('departmentHint'),
                            prefixIcon: Icons.account_balance_outlined,
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return context.tr('enterDepartment');
                              }
                              return null;
                            },
                          ),
                  ),
                  const SizedBox(height: 40),

                  // Register button
                  Consumer<AuthProvider>(
                    builder: (context, auth, _) {
                      return CustomButton(
                        text: context.tr('createAccount'),
                        isLoading: auth.isLoading,
                        onPressed: _handleRegister,
                      );
                    },
                  ),

                  const SizedBox(height: 24),

                  // Login link
                  Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          context.tr('haveAccount'),
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(
                            context.tr('signIn'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Role Switcher ──────────────────────────────────────────

  Widget _buildRoleSwitcher() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.backgroundSecondary,
        borderRadius: BorderRadius.circular(AppConstants.borderRadiusMd),
      ),
      child: Row(
        children: [
          _buildRoleTab('student', context.tr('student'), Icons.school_outlined),
          _buildRoleTab('doctor', context.tr('doctor'), Icons.workspace_premium_outlined),
        ],
      ),
    );
  }

  Widget _buildRoleTab(String role, String label, IconData icon) {
    final isSelected = _selectedRole == role;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          setState(() => _selectedRole = role);
        },
        child: AnimatedContainer(
          duration: AppConstants.animNormal,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(
              AppConstants.borderRadiusSm,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isSelected ? AppColors.primary : AppColors.textMuted,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
