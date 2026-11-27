import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:meqyas/app/theme/app_colors.dart';
import 'package:meqyas/core/widgets/motion/project_step_transition.dart';

/// 4-step project wizard bar matching the real-world workshop flow:
/// 1 · القياسات  →  2 · مراجعة البضاعة  →  3 · السلة والطلب  →  4 · القصّ
/// (Cut optimization runs automatically in the background after Step 1.)
class ProjectStepperBar extends StatelessWidget {
  final String projectId;
  final String workshopId;

  /// Active step (1..4)
  final int activeStep;

  /// Optional callback when a step is tapped (overrides default navigation if provided)
  final ValueChanged<int>? onStepTapped;

  const ProjectStepperBar({
    super.key,
    required this.projectId,
    required this.workshopId,
    required this.activeStep,
    this.onStepTapped,
  });

  static const _steps = [
    (step: 1, label: '1 · القياسات'),
    (step: 2, label: '2 · مراجعة البضاعة'),
    (step: 3, label: '3 · السلة والطلب'),
    (step: 4, label: '4 · القصّ'),
  ];

  void _handleTap(BuildContext context, int step) {
    if (step == activeStep) return;
    HapticFeedback.selectionClick();

    if (onStepTapped != null) {
      onStepTapped!(step);
      return;
    }

    final isBackward = step < activeStep;
    switch (step) {
      case 1:
        context.go(
          '/dashboard/owner/projects/$projectId?workshopId=$workshopId',
        );
        break;
      case 2:
        final path =
            '/dashboard/owner/projects/$projectId/requirements?workshopId=$workshopId';
        if (isBackward || activeStep == 1) {
          context.go(path);
        } else {
          context.push(path);
        }
        break;
      case 3:
        final path =
            '/dashboard/owner/cart?projectId=$projectId&workshopId=$workshopId';
        if (isBackward) {
          context.go(path);
        } else {
          context.push(path);
        }
        break;
      case 4:
        context.push(
          '/dashboard/owner/cut-plan?projectId=$projectId&workshopId=$workshopId',
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? AppColors.amberPrimary : AppColors.goldPrimary;

    final prevStep = ProjectStepTransition.previousStepFor(projectId);
    final beginProgress = ((prevStep ?? activeStep).clamp(1, 4)) / 4.0;
    final endProgress = (activeStep.clamp(1, 4)) / 4.0;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                for (var i = 0; i < _steps.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: _StepPill(
                      label: _steps[i].label,
                      isActive: _steps[i].step == activeStep,
                      isCompleted: _steps[i].step < activeStep,
                      isDark: isDark,
                      activeColor: activeColor,
                      onTap: () => _handleTap(context, _steps[i].step),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            // Animated step progress track (glides smoothly RTL as user moves between steps)
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 3,
                width: double.infinity,
                color: isDark
                    ? AppColors.darkBorder.withValues(alpha: 0.7)
                    : const Color(0xFFE2E8F0),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('step-progress-$projectId-$activeStep'),
                  tween: Tween<double>(begin: beginProgress, end: endProgress),
                  duration: const Duration(milliseconds: 360),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: value.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: LinearGradient(
                              colors: [
                                activeColor,
                                activeColor.withValues(alpha: 0.72),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepPill extends StatefulWidget {
  final String label;
  final bool isActive;
  final bool isCompleted;
  final bool isDark;
  final Color activeColor;
  final VoidCallback onTap;

  const _StepPill({
    required this.label,
    required this.isActive,
    required this.isCompleted,
    required this.isDark,
    required this.activeColor,
    required this.onTap,
  });

  @override
  State<_StepPill> createState() => _StepPillState();
}

class _StepPillState extends State<_StepPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isActive
        ? (widget.isDark
            ? widget.activeColor.withValues(alpha: 0.16)
            : widget.activeColor.withValues(alpha: 0.08))
        : (widget.isDark ? AppColors.darkCard : Colors.white);

    final borderColor = widget.isActive
        ? widget.activeColor
        : (widget.isCompleted
            ? AppColors.success.withValues(alpha: 0.5)
            : (widget.isDark ? AppColors.darkBorder : const Color(0xFFDCE3EC)));

    final textColor = widget.isActive
        ? widget.activeColor
        : (widget.isCompleted
            ? (widget.isDark ? AppColors.slate200 : AppColors.slate700)
            : (widget.isDark ? AppColors.slate400 : const Color(0xFF475569)));

    return AnimatedScale(
      scale: _pressed ? 0.96 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: borderColor,
                width: widget.isActive ? 1.6 : 1.0,
              ),
              boxShadow: widget.isActive
                  ? [
                      BoxShadow(
                        color: widget.activeColor.withValues(alpha: 0.18),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : const [],
            ),
            alignment: Alignment.center,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.isCompleted) ...[
                    const Icon(
                      Icons.check_circle_rounded,
                      size: 13,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 3),
                  ],
                  Text(
                    widget.label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          widget.isActive ? FontWeight.w800 : FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}


