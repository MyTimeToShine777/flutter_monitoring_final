import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../theme/app_theme.dart';

/// Claymorphic Container — a 3D "clay" surface widget
/// with configurable raised/sunken/flat variants.
///
/// Usage:
/// ```dart
/// ClayContainer(
///   child: Text('Hello Clay'),
///   variant: ClayVariant.raised,
/// )
/// ```
enum ClayVariant { raised, sunken, flat }

class ClayContainer extends StatelessWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final double borderRadius;
  final ClayVariant variant;
  final Color? color;
  final Gradient? gradient;

  const ClayContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.borderRadius = 20,
    this.variant = ClayVariant.raised,
    this.color,
    this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final decoration = _getDecoration(isDark);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: width,
      height: height,
      margin: margin,
      padding: padding ?? EdgeInsets.all(16.w),
      decoration: gradient != null
          ? BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(borderRadius),
              boxShadow: decoration.boxShadow,
            )
          : decoration,
      child: child,
    );
  }

  BoxDecoration _getDecoration(bool isDark) {
    switch (variant) {
      case ClayVariant.raised:
        return AppTheme.clayRaised(
          radius: borderRadius,
          color: color,
          isDark: isDark,
        );
      case ClayVariant.sunken:
        return AppTheme.claySunken(
          radius: borderRadius,
          color: color,
          isDark: isDark,
        );
      case ClayVariant.flat:
        return AppTheme.clayFlat(
          radius: borderRadius,
          color: color,
          isDark: isDark,
        );
    }
  }
}

/// A clay icon button with pressed animation
class ClayIconButton extends StatefulWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final Color? iconColor;
  final double size;

  const ClayIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.iconColor,
    this.size = 48,
  });

  @override
  State<ClayIconButton> createState() => _ClayIconButtonState();
}

class _ClayIconButtonState extends State<ClayIconButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) {
        setState(() => _isPressed = false);
        widget.onPressed();
      },
      onTapCancel: () => setState(() => _isPressed = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: widget.size,
        height: widget.size,
        decoration: _isPressed
            ? AppTheme.claySunken(radius: widget.size / 2, isDark: isDark)
            : AppTheme.clayRaised(radius: widget.size / 2, isDark: isDark),
        child: Icon(
          widget.icon,
          color: widget.iconColor ?? AppTheme.primaryColor,
          size: widget.size * 0.5,
        ),
      ),
    );
  }
}

/// A clay chip/badge for status indicators
class ClayChip extends StatelessWidget {
  final String label;
  final Color color;
  final IconData? icon;

  const ClayChip({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: color.withOpacity(0.3)),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, color: color, size: 14),
            SizedBox(width: 4.w),
          ],
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12.sp,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
