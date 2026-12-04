import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Frosted-glass container (blurred backdrop + translucent tint + thin border).
class Frosted extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final double blur;
  final double tintOpacity;
  final EdgeInsetsGeometry? padding;

  const Frosted({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(24)),
    this.blur = 18,
    this.tintOpacity = 0.10,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: tintOpacity + 0.05),
                Colors.white.withValues(alpha: tintOpacity),
              ],
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Campus background image with a navy overlay. Falls back to a gradient if
/// the asset is missing, so the app never breaks without the picture.
class AppBackground extends StatelessWidget {
  final double overlayOpacity;
  final Widget? child;

  const AppBackground({super.key, this.overlayOpacity = 0.35, this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/login_bg.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.navy, AppColors.navyMid],
              ),
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.navy.withValues(alpha: overlayOpacity),
                AppColors.navyDeep.withValues(alpha: overlayOpacity + 0.25),
              ],
            ),
          ),
        ),
        if (child != null) child!,
      ],
    );
  }
}

/// Round gold "seal" logo used on the login screen and the sidebar.
class BrandSeal extends StatelessWidget {
  final double size;
  const BrandSeal({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6E27A), AppColors.gold, Color(0xFFC9A82B)],
        ),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: AppColors.gold.withValues(alpha: 0.45),
            blurRadius: 16,
          ),
        ],
      ),
      child: Icon(Icons.calendar_month_rounded,
          color: AppColors.navy, size: size * 0.55),
    );
  }
}
