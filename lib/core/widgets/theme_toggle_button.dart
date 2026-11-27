import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../features/home/presentation/home_screen.dart';

/// Compact, animated Light (White & Gold) / Dark theme toggle button.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IconButton(
      tooltip: isDark ? 'الوضع الفاتح (أبيض وذهبي)' : 'الوضع الداكن',
      visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
      style: IconButton.styleFrom(
        backgroundColor: isDark
            ? AppColors.amberPrimary.withValues(alpha: 0.14)
            : AppColors.goldSubtle,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: BorderSide(
            color: isDark
                ? AppColors.amberLight.withValues(alpha: 0.35)
                : AppColors.goldPrimary.withValues(alpha: 0.45),
          ),
        ),
      ),
      onPressed: () {
        HapticFeedback.selectionClick();
        ref.read(themeModeProvider.notifier).toggle();
      },
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 240),
        transitionBuilder: (child, anim) => RotationTransition(
          turns: Tween<double>(begin: 0.85, end: 1.0).animate(anim),
          child: ScaleTransition(scale: anim, child: child),
        ),
        child: Icon(
          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          key: ValueKey(isDark),
          size: compact ? 18 : 20,
          color: isDark ? AppColors.amberLight : AppColors.goldDarkText,
        ),
      ),
    );
  }
}
