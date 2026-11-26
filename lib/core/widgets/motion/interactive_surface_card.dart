import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';

/// Tactile interactive card with smooth hover border glow, subtle surface lift,
/// and responsive press scale animation.
class InteractiveSurfaceCard extends StatefulWidget {
  const InteractiveSurfaceCard({
    super.key,
    required this.child,
    this.onTap,
    this.accentColor,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.padding,
    this.highlighted = false,
    this.backgroundColor,
    this.hoverBackgroundColor,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? accentColor;
  final BorderRadiusGeometry borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool highlighted;
  final Color? backgroundColor;
  final Color? hoverBackgroundColor;
  final Color? borderColor;

  @override
  State<InteractiveSurfaceCard> createState() => _InteractiveSurfaceCardState();
}

class _InteractiveSurfaceCardState extends State<InteractiveSurfaceCard> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final accent = widget.accentColor ?? AppColors.amberLight;

    final baseBg =
        widget.backgroundColor ??
        (isDark ? AppColors.darkCard : AppColors.lightSurface);
    final hoverBg =
        widget.hoverBackgroundColor ??
        (isDark ? AppColors.darkCardHover : AppColors.lightCard);
    final baseBorder =
        widget.borderColor ??
        (isDark ? AppColors.darkBorder : AppColors.lightBorder);

    final activeBorder = widget.highlighted
        ? accent
        : (_isHovered ? accent.withValues(alpha: 0.55) : baseBorder);

    final effectiveBg = _isHovered && widget.onTap != null ? hoverBg : baseBg;
    final scale = !disableAnimations && _isPressed ? 0.985 : 1.0;

    final resolvedRadius = widget.borderRadius.resolve(
      Directionality.of(context),
    );

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : MouseCursor.defer,
      onEnter: (_) {
        if (mounted && !_isHovered) setState(() => _isHovered = true);
      },
      onExit: (_) {
        if (mounted && (_isHovered || _isPressed)) {
          setState(() {
            _isHovered = false;
            _isPressed = false;
          });
        }
      },
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: effectiveBg,
            borderRadius: resolvedRadius,
            border: Border.all(
              color: activeBorder,
              width: widget.highlighted || _isHovered ? 1.25 : 1.0,
            ),
            boxShadow: _isHovered && widget.onTap != null
                ? [
                    BoxShadow(
                      color: (isDark ? Colors.black : accent).withValues(
                        alpha: isDark ? 0.28 : 0.10,
                      ),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : (isDark
                      ? const []
                      : [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]),
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: resolvedRadius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: resolvedRadius,
              onTap: widget.onTap,
              onTapDown: widget.onTap != null
                  ? (_) => setState(() => _isPressed = true)
                  : null,
              onTapUp: widget.onTap != null
                  ? (_) => setState(() => _isPressed = false)
                  : null,
              onTapCancel: widget.onTap != null
                  ? () => setState(() => _isPressed = false)
                  : null,
              splashColor: accent.withValues(alpha: 0.12),
              highlightColor: accent.withValues(alpha: 0.05),
              child: widget.padding != null
                  ? Padding(padding: widget.padding!, child: widget.child)
                  : widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
