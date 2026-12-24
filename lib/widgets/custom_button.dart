import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';

class CustomButton extends StatelessWidget {
  const CustomButton({
    required this.label,
    required this.onPressed,
    this.icon,
    this.height = 52,
    this.isLoading = false,
    this.isOutlined = false,
    this.isDanger = false,
    this.showGoogleLogo = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;
  final bool isLoading;
  final bool isOutlined;

  /// Red, for something that cannot be undone.
  final bool isDanger;
  final bool showGoogleLogo;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    // A long label shrinks instead of being cut off.
    final child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: isOutlined ? AppColors.primary : Colors.white,
            ),
          )
        : FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              children: [
                if (showGoogleLogo) ...[
                  SvgPicture.asset('assets/images/google_logo.svg', width: 20),
                  const SizedBox(width: 12),
                ],
                if (icon != null) ...[
                  Icon(icon, size: 19),
                  const SizedBox(width: 8),
                ],
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          );

    if (isOutlined) {
      final colors = Theme.of(context).colorScheme;
      return SizedBox(
        width: double.infinity,
        height: height,
        child: OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: isDanger ? colors.error : null,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            shape: shape,
          ),
          child: child,
        ),
      );
    }

    return Opacity(
      opacity: onPressed == null && !isLoading ? .55 : 1,
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: isDanger
                ? AppColors.dangerGradient
                : AppColors.signatureGradient,
            borderRadius: BorderRadius.circular(12),
          ),
          child: ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              disabledBackgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              foregroundColor: Colors.white,
              disabledForegroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              shape: shape,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
