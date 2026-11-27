import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:maqyas_engine/maqyas_engine.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../core/widgets/motion/animated_counter_text.dart';

class CutSummaryCard extends StatefulWidget {
  final OptimizationSummary summary;
  final bool isDark;
  final VoidCallback onRefresh;

  const CutSummaryCard({
    super.key,
    required this.summary,
    required this.isDark,
    required this.onRefresh,
  });

  @override
  State<CutSummaryCard> createState() => _CutSummaryCardState();
}

class _CutSummaryCardState extends State<CutSummaryCard> {
  double _refreshTurns = 0.0;

  void _handleRefresh() {
    HapticFeedback.selectionClick();
    setState(() => _refreshTurns += 1.0);
    widget.onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final summary = widget.summary;
    final isDark = widget.isDark;
    final usedRemnants = summary.remnantsReused > 0;
    final accent = AppColors.accent(isDark);
    final accentText = AppColors.accentText(isDark);
    final efficiencyPct = (100.0 - summary.scrapPercentage).clamp(0.0, 100.0);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: usedRemnants
              ? [
                  AppColors.success.withValues(alpha: isDark ? 0.16 : 0.10),
                  accent.withValues(alpha: isDark ? 0.10 : 0.06),
                ]
              : (isDark
                  ? [
                      AppColors.amberPrimary.withValues(alpha: 0.14),
                      AppColors.amberPrimary.withValues(alpha: 0.05),
                    ]
                  : [
                      AppColors.lightSurface,
                      AppColors.goldContainer.withValues(alpha: 0.7),
                    ]),
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: usedRemnants
              ? AppColors.success.withValues(alpha: 0.4)
              : (isDark
                  ? AppColors.amberPrimary.withValues(alpha: 0.3)
                  : AppColors.lightBorder),
        ),
        boxShadow: isDark
            ? const []
            : [
                BoxShadow(
                  color: AppColors.goldPrimary.withValues(alpha: 0.08),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Title row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: (usedRemnants ? AppColors.success : accent)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(
                  usedRemnants
                      ? Icons.recycling_rounded
                      : Icons.content_cut_rounded,
                  color: usedRemnants ? AppColors.success : accentText,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ملخص خطة القص',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: isDark
                            ? Colors.white
                            : AppColors.lightTextPrimary,
                      ),
                    ),
                    Text(
                      'كفاءة الاستغلال: ${efficiencyPct.toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.slate400
                            : AppColors.lightTextSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: isDark
                    ? AppColors.darkCard.withValues(alpha: 0.7)
                    : AppColors.lightSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                  side: BorderSide(
                    color: isDark
                        ? AppColors.darkBorder
                        : AppColors.lightBorder,
                  ),
                ),
                child: InkWell(
                  onTap: _handleRefresh,
                  borderRadius: BorderRadius.circular(9),
                  child: Tooltip(
                    message: 'إعادة الحساب',
                    child: Padding(
                      padding: const EdgeInsets.all(7),
                      child: AnimatedRotation(
                        turns: _refreshTurns,
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 18,
                          color: accentText,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Animated efficiency bar
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 5,
              width: double.infinity,
              color: isDark
                  ? AppColors.darkBorder.withValues(alpha: 0.7)
                  : AppColors.lightBorderSubtle,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: efficiencyPct / 100.0),
                duration: const Duration(milliseconds: 650),
                curve: Curves.easeOutCubic,
                builder: (context, value, _) {
                  final barColor = summary.scrapPercentage > 15
                      ? AppColors.warning
                      : (usedRemnants ? AppColors.success : accent);
                  return Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: value.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          gradient: LinearGradient(
                            colors: [barColor, barColor.withValues(alpha: 0.7)],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Stats row with animated counters
          Row(
            children: [
              _AnimatedCountStat(
                icon: Icons.view_column_rounded,
                label: 'قضبان جديدة',
                intValue: summary.totalBarsNeeded,
                color: accentText,
                bgAccent: accent,
                isDark: isDark,
              ),
              if (usedRemnants) ...[
                const SizedBox(width: 8),
                _AnimatedCountStat(
                  icon: Icons.layers_rounded,
                  label: 'فضلات مستخدمة',
                  intValue: summary.remnantsReused,
                  color: AppColors.success,
                  bgAccent: AppColors.success,
                  isDark: isDark,
                ),
              ],
              const SizedBox(width: 8),
              _AnimatedDoubleStat(
                icon: Icons.delete_outline_rounded,
                label: 'نسبة الهدر',
                value: summary.scrapPercentage,
                suffix: '%',
                decimals: 1,
                color: summary.scrapPercentage > 15
                    ? AppColors.error
                    : (isDark ? AppColors.warning : AppColors.goldHover),
                bgAccent: summary.scrapPercentage > 15
                    ? AppColors.error
                    : accent,
                isDark: isDark,
              ),
              const SizedBox(width: 8),
              _AnimatedDoubleStat(
                icon: Icons.recycling_rounded,
                label: 'فضلات جديدة',
                value: summary.totalReusableRemnantsCm,
                suffix: ' سم',
                decimals: 0,
                color: isDark ? AppColors.warning : AppColors.goldDarkText,
                bgAccent: accent,
                isDark: isDark,
              ),
            ],
          ),

          // Savings banner
          if (usedRemnants) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: AppColors.success.withValues(alpha: 0.28),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.savings_rounded,
                    size: 16,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'وُفِّر ≈ ${summary.barsSavedByRemnants.toStringAsFixed(1)} قضيب بفضل الفضلات المخزنة',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.success,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AnimatedCountStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final int intValue;
  final Color color;
  final Color bgAccent;
  final bool isDark;

  const _AnimatedCountStat({
    required this.icon,
    required this.label,
    required this.intValue,
    required this.color,
    required this.bgAccent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        decoration: BoxDecoration(
          color: isDark
              ? bgAccent.withValues(alpha: 0.09)
              : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isDark
                ? bgAccent.withValues(alpha: 0.24)
                : AppColors.lightBorder,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(height: 4),
            AnimatedCounterText(
              value: intValue,
              style: TextStyle(
                fontWeight: FontWeight.w900,
                color: color,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.slate400
                    : AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedDoubleStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final double value;
  final String suffix;
  final int decimals;
  final Color color;
  final Color bgAccent;
  final bool isDark;

  const _AnimatedDoubleStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.suffix,
    required this.decimals,
    required this.color,
    required this.bgAccent,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
        decoration: BoxDecoration(
          color: isDark
              ? bgAccent.withValues(alpha: 0.09)
              : AppColors.lightSurface,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isDark
                ? bgAccent.withValues(alpha: 0.24)
                : AppColors.lightBorder,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 17),
            const SizedBox(height: 4),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: value),
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              builder: (context, animated, _) {
                return Text(
                  '${animated.toStringAsFixed(decimals)}$suffix',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    color: color,
                    fontSize: 14,
                  ),
                );
              },
            ),
            const SizedBox(height: 1),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isDark
                    ? AppColors.slate400
                    : AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
