import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:maqyas_engine/maqyas_engine.dart';
import '../../../../app/theme/app_colors.dart';

class ItemGroupSection extends StatefulWidget {
  final String itemCode;
  final List<BarCuttingPlan> barPlans;
  final bool isDark;

  const ItemGroupSection({
    super.key,
    required this.itemCode,
    required this.barPlans,
    required this.isDark,
  });

  @override
  State<ItemGroupSection> createState() => _ItemGroupSectionState();
}

class _ItemGroupSectionState extends State<ItemGroupSection> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final accent = AppColors.accent(isDark);

    final baseName = canonicalBarNameArabic(widget.itemCode) ??
        (widget.barPlans.isNotEmpty && widget.barPlans.first.cuts.isNotEmpty
            ? widget.barPlans.first.cuts.first.nameArabic
            : widget.itemCode);
    final colorLabel = widget.barPlans.isNotEmpty &&
            widget.barPlans.first.color.trim().isNotEmpty
        ? profileColorLabelAr(widget.barPlans.first.color)
        : '';
    final nameArabic =
        colorLabel.isNotEmpty ? '$baseName — $colorLabel' : baseName;

    final totalCuts = widget.barPlans
        .fold<int>(0, (sum, b) => sum + b.cuts.length);
    final remnantsInGroup =
        widget.barPlans.where((b) => b.isFromRemnant).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: AppColors.goldPrimary.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        children: [
          // Header
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _expanded = !_expanded);
            },
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 4,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [accent, accent.withValues(alpha: 0.55)],
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nameArabic,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: isDark
                                ? Colors.white
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${widget.barPlans.length} قضيب · $totalCuts قطعة',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.slate400
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                            if (remnantsInGroup > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.success
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$remnantsInGroup من فضلة مخزنة',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.success,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: _expanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: isDark
                          ? AppColors.slate300
                          : AppColors.lightTextSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Smooth Animated Expand/Collapse for Bar Plans
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Column(
                    children: [
                      Divider(
                        height: 1,
                        color: isDark
                            ? AppColors.darkBorderSubtle
                            : AppColors.lightBorderSubtle,
                      ),
                      const SizedBox(height: 10),
                      ...widget.barPlans.map(
                        (bar) => _BarPlanCard(
                          bar: bar,
                          isDark: isDark,
                        ),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class _BarPlanCard extends StatefulWidget {
  final BarCuttingPlan bar;
  final bool isDark;

  const _BarPlanCard({required this.bar, required this.isDark});

  @override
  State<_BarPlanCard> createState() => _BarPlanCardState();
}

class _BarPlanCardState extends State<_BarPlanCard> {
  int? _selectedCutIndex;

  void _toggleCut(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedCutIndex = _selectedCutIndex == index ? null : index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bar = widget.bar;
    final isDark = widget.isDark;
    final isRemnantSource = bar.isFromRemnant;
    final accent = AppColors.accent(isDark);
    final accentText = AppColors.accentText(isDark);

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      decoration: BoxDecoration(
        color: isRemnantSource
            ? AppColors.success.withValues(alpha: isDark ? 0.07 : 0.05)
            : (isDark ? AppColors.darkBackground : AppColors.lightCard),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isRemnantSource
              ? AppColors.success.withValues(alpha: 0.35)
              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Bar header (overflow-safe)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                Icon(
                  isRemnantSource
                      ? Icons.layers_rounded
                      : Icons.view_column_rounded,
                  size: 16,
                  color: isRemnantSource ? AppColors.success : accentText,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: isRemnantSource
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'فضلة مخزنة — ${bar.sourceRemnantLengthCm?.toStringAsFixed(1)} سم',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: AppColors.success,
                              ),
                            ),
                            if (bar.sourceRemnantProjectName != null)
                              Text(
                                'من مشروع: ${bar.sourceRemnantProjectName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.slate400
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                          ],
                        )
                      : Text(
                          'قضيب #${bar.barNumber} — ${bar.totalBarLengthCm.toStringAsFixed(0)} سم',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? Colors.white
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                // Remaining pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: bar.isRemnantUseful
                        ? (isDark
                            ? AppColors.warning.withValues(alpha: 0.16)
                            : AppColors.goldContainer)
                        : (isDark
                            ? AppColors.slate700.withValues(alpha: 0.5)
                            : AppColors.slate200.withValues(alpha: 0.7)),
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(
                      color: bar.isRemnantUseful
                          ? accent.withValues(alpha: 0.35)
                          : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    'متبقي ${bar.remainingLengthCm.toStringAsFixed(1)} سم ${bar.isRemnantUseful ? "(فضلة)" : "(هدر)"}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: bar.isRemnantUseful
                          ? (isDark ? AppColors.warning : AppColors.goldDarkText)
                          : (isDark ? AppColors.slate400 : AppColors.slate600),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Precision Animated Visual Bar with Crisp Saw-Cut Line Separators
          _VisualBar(
            bar: bar,
            isDark: isDark,
            selectedCutIndex: _selectedCutIndex,
            onCutTap: _toggleCut,
          ),

          // Interactive Cut Chips (sync-highlighted with bar segments)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: bar.cuts.asMap().entries.map((e) {
                final i = e.key;
                final idx = i + 1;
                final cut = e.value;
                final isSelected = _selectedCutIndex == i;
                final dirTag = cut.itemCode == 'screen_vertical'
                    ? 'عامودي'
                    : (cut.itemCode == 'screen_horizontal' ? 'أفقي' : null);

                final chipAccent =
                    cut.isFromRemnant ? AppColors.success : accent;

                return GestureDetector(
                  onTap: () => _toggleCut(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? chipAccent.withValues(alpha: isDark ? 0.28 : 0.18)
                          : (cut.isFromRemnant
                              ? AppColors.success.withValues(alpha: 0.12)
                              : (isDark
                                  ? AppColors.darkCard
                                  : AppColors.lightSurface)),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? chipAccent
                            : (cut.isFromRemnant
                                ? AppColors.success.withValues(alpha: 0.4)
                                : (isDark
                                    ? AppColors.darkBorder
                                    : AppColors.lightBorder)),
                        width: isSelected ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: chipAccent.withValues(
                              alpha: isSelected ? 0.9 : 0.16,
                            ),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            '#$idx',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isSelected
                                  ? Colors.white
                                  : (cut.isFromRemnant
                                      ? AppColors.success
                                      : accentText),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${cut.lengthCm.toStringAsFixed(1)} سم'
                          '${dirTag != null ? " · $dirTag" : ""}'
                          '${cut.unitTag != null ? " · ${cut.unitTag}" : ""}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight:
                                isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isDark
                                ? AppColors.slate100
                                : AppColors.lightTextPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisualBar extends StatelessWidget {
  final BarCuttingPlan bar;
  final bool isDark;
  final int? selectedCutIndex;
  final ValueChanged<int> onCutTap;

  const _VisualBar({
    required this.bar,
    required this.isDark,
    required this.selectedCutIndex,
    required this.onCutTap,
  });

  @override
  Widget build(BuildContext context) {
    final usable = bar.totalBarLengthCm - bar.trimLossCm;
    if (usable <= 0) return const SizedBox.shrink();

    final separatorColor = isDark ? AppColors.darkBackground : Colors.white;
    final remFlex = (bar.remainingLengthCm * 10).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: TweenAnimationBuilder<double>(
        key: ValueKey('bar-anim-${bar.itemCode}-${bar.barNumber}-${bar.cuts.length}'),
        tween: Tween<double>(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 540),
        curve: Curves.easeOutCubic,
        builder: (context, reveal, child) {
          return ClipRect(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: reveal.clamp(0.02, 1.0),
              child: child,
            ),
          );
        },
        child: Container(
          height: 36,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(9),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < bar.cuts.length; i++) ...[
                // Crisp saw-cut line separator between consecutive cuts
                if (i > 0)
                  Container(
                    width: 2.2,
                    color: separatorColor,
                  ),
                _buildCutSegment(
                  index: i,
                  cut: bar.cuts[i],
                  usable: usable,
                ),
              ],
              // Saw-cut line separator between last cut and remaining remnant/waste
              if (bar.cuts.isNotEmpty && remFlex > 0)
                Container(
                  width: 2.2,
                  color: separatorColor,
                ),
              // Remaining remnant / waste segment
              if (remFlex > 0)
                Flexible(
                  flex: remFlex.clamp(1, 100000),
                  child: Container(
                    decoration: BoxDecoration(
                      color: bar.isRemnantUseful
                          ? (isDark
                              ? AppColors.warning.withValues(alpha: 0.20)
                              : AppColors.goldContainer)
                          : (isDark
                              ? AppColors.slate800
                              : AppColors.slate100),
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: (bar.remainingLengthCm / usable) > 0.07
                        ? FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '${bar.remainingLengthCm.toStringAsFixed(0)} سم',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: bar.isRemnantUseful
                                    ? (isDark
                                        ? AppColors.warning
                                        : AppColors.goldDarkText)
                                    : (isDark
                                        ? AppColors.slate400
                                        : AppColors.slate500),
                              ),
                            ),
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCutSegment({
    required int index,
    required PlannedCut cut,
    required double usable,
  }) {
    final flex = (cut.lengthCm * 10).round().clamp(1, 100000);
    final fraction = (cut.lengthCm / usable).clamp(0.0, 1.0);
    final isSelected = selectedCutIndex == index;
    final hasSelection = selectedCutIndex != null;
    final isEven = index.isEven;

    // Alternating shades make adjacent cuts unmistakably distinct
    final Color baseColor;
    if (cut.isFromRemnant) {
      baseColor = isEven ? const Color(0xFF10B981) : const Color(0xFF059669);
    } else if (isDark) {
      baseColor = isEven ? const Color(0xFFD97706) : const Color(0xFFB45309);
    } else {
      baseColor = isEven ? const Color(0xFFC5932A) : const Color(0xFFA6781E);
    }

    final opacity = hasSelection ? (isSelected ? 1.0 : 0.45) : 1.0;

    return Flexible(
      flex: flex,
      child: GestureDetector(
        onTap: () => onCutTap(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                baseColor.withValues(alpha: opacity),
                baseColor.withValues(alpha: opacity * 0.86),
              ],
            ),
            border: isSelected
                ? Border.all(color: Colors.white, width: 1.8)
                : null,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: fraction > 0.055
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    cut.lengthCm.toStringAsFixed(0),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: isSelected ? 12 : 11,
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
