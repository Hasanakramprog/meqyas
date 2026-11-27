import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Tracks the user's movement across the 4-step project workflow
/// (`1 · القياسات` → `2 · مراجعة البضاعة` → `3 · السلة والطلب` → `4 · القصّ`)
/// and builds RTL-aware directional shared-axis page transitions.
class ProjectStepTransition {
  ProjectStepTransition._();

  static int? _lastStep;
  static String? _lastProjectId;
  static int? _previousStepForBar;
  static String? _previousProjectIdForBar;

  /// Returns the step the user just navigated from for [projectId],
  /// so [ProjectStepperBar] can smoothly animate its progress indicator
  /// from the previous step to the current one.
  static int? previousStepFor(String projectId) {
    if (_previousProjectIdForBar == projectId) {
      return _previousStepForBar;
    }
    return null;
  }

  /// Builds a [CustomTransitionPage] with a smooth directional slide + fade
  /// matching the step order in RTL (forward enters from left, backward enters
  /// from right) or LTR (forward enters from right, backward enters from left).
  static CustomTransitionPage<T> buildPage<T>({
    required GoRouterState state,
    required int step,
    required String? projectId,
    required Widget child,
  }) {
    final sameProject =
        projectId != null &&
        projectId.isNotEmpty &&
        _lastProjectId == projectId;

    final int direction;
    if (sameProject && _lastStep != null && _lastStep != step) {
      direction = step > _lastStep! ? 1 : -1;
      _previousStepForBar = _lastStep;
      _previousProjectIdForBar = projectId;
    } else {
      direction = 0;
      _previousStepForBar = null;
      _previousProjectIdForBar = projectId;
    }

    _lastStep = step;
    _lastProjectId = projectId;

    return CustomTransitionPage<T>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 250),
      transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return FadeTransition(opacity: animation, child: pageChild);
        }

        final isRtl = Directionality.of(context) == TextDirection.rtl;

        // Entering animation
        final curvedIn = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );

        final fadeIn = CurvedAnimation(
          parent: animation,
          curve: const Interval(0.0, 0.78, curve: Curves.easeOut),
          reverseCurve: const Interval(0.2, 1.0, curve: Curves.easeIn),
        );

        final Offset beginOffset;
        if (direction == 0) {
          // Entering workflow from outside (dashboard / projects list)
          beginOffset = const Offset(0, 0.04);
        } else {
          // RTL: forward (1 -> 2) slides in from left (-dx); backward (2 -> 1) from right (+dx)
          final sign = isRtl ? -direction : direction;
          beginOffset = Offset(sign * 0.16, 0);
        }

        // Subtle parallax shift when another step pushes on top of this one
        final curvedOut = CurvedAnimation(
          parent: secondaryAnimation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        final exitSign = isRtl ? 1.0 : -1.0;
        final secondarySlide = Tween<Offset>(
          begin: Offset.zero,
          end: Offset(exitSign * 0.06, 0),
        ).animate(curvedOut);

        final secondaryFade = Tween<double>(
          begin: 1.0,
          end: 0.92,
        ).animate(curvedOut);

        return SlideTransition(
          position: secondarySlide,
          child: FadeTransition(
            opacity: secondaryFade,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: beginOffset,
                end: Offset.zero,
              ).animate(curvedIn),
              child: FadeTransition(
                opacity: fadeIn,
                child: pageChild,
              ),
            ),
          ),
        );
      },
    );
  }
}
