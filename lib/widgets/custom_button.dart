import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/constants.dart';

/// ═══════════════════════════════════════════════════════════════════════
/// Custom Button — 2026 Premium Design
/// Gradient, outlined, and text variants with press micro-animation.
/// ═══════════════════════════════════════════════════════════════════════

enum ButtonVariant { gradient, filled, outlined, text }

class CustomButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final ButtonVariant variant;
  final LinearGradient? gradient;
  final Color? textColor;
  final double? width;
  final double height;
  final double borderRadius;

  const CustomButton({
    super.key,
    required this.text,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.variant = ButtonVariant.gradient,
    this.gradient,
    this.textColor,
    this.width,
    this.height = AppConstants.buttonHeight,
    this.borderRadius = AppConstants.borderRadiusLg,
  });

  @override
  State<CustomButton> createState() => _CustomButtonState();
}

class _CustomButtonState extends State<CustomButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: AppConstants.animFast,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.96).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (widget.onPressed != null && !widget.isLoading) {
      _scaleController.forward();
    }
  }

  void _onTapUp(TapUpDetails _) {
    _scaleController.reverse();
  }

  void _onTapCancel() {
    _scaleController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = widget.onPressed == null || widget.isLoading;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: () {
        if (!isDisabled) {
          HapticFeedback.lightImpact();
          widget.onPressed!();
        }
      },
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) => Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        ),
        child: AnimatedOpacity(
          duration: AppConstants.animFast,
          opacity: isDisabled ? 0.5 : 1.0,
          child: _buildButton(),
        ),
      ),
    );
  }

  Widget _buildButton() {
    switch (widget.variant) {
      case ButtonVariant.gradient:
        return _buildGradientButton();
      case ButtonVariant.filled:
        return _buildFilledButton();
      case ButtonVariant.outlined:
        return _buildOutlinedButton();
      case ButtonVariant.text:
        return _buildTextButton();
    }
  }

  // ─── Gradient Button ────────────────────────────────────────

  Widget _buildGradientButton() {
    final gradient = widget.gradient ?? AppColors.primaryGradient;

    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(child: _buildContent(Colors.white)),
    );
  }

  // ─── Filled Button ──────────────────────────────────────────

  Widget _buildFilledButton() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(widget.borderRadius),
      ),
      child: Center(child: _buildContent(Colors.white)),
    );
  }

  // ─── Outlined Button ────────────────────────────────────────

  Widget _buildOutlinedButton() {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Center(
        child: _buildContent(widget.textColor ?? AppColors.textPrimary),
      ),
    );
  }

  // ─── Text Button ────────────────────────────────────────────

  Widget _buildTextButton() {
    return Container(
      width: widget.width,
      height: widget.height,
      color: Colors.transparent,
      child: Center(
        child: _buildContent(widget.textColor ?? AppColors.primary),
      ),
    );
  }

  // ─── Content ────────────────────────────────────────────────

  Widget _buildContent(Color color) {
    if (widget.isLoading) {
      return SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          valueColor: AlwaysStoppedAnimation<Color>(color),
        ),
      );
    }

    if (widget.icon != null) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(widget.icon, size: 20, color: color),
          const SizedBox(width: 10),
          Text(
            widget.text,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: widget.textColor ?? color,
            ),
          ),
        ],
      );
    }

    return Text(
      widget.text,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: widget.textColor ?? color,
      ),
    );
  }
}
