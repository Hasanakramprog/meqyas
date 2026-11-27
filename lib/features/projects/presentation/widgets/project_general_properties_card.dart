import 'package:flutter/material.dart';
import 'package:maqyas_engine/maqyas_engine.dart';
import 'package:meqyas/app/theme/app_colors.dart';
import '../../domain/models/project.dart';
import 'project_deductions_sheet.dart';

/// Collapsible General Project Properties card ("الخصائص العامة للمشروع")
/// shown at the top of Step 1 ("1 · القياسات").
/// Auto-collapses into a compact summary strip once units exist so daily
/// measurement entry has maximum screen space, and expands smoothly on tap.
class ProjectGeneralPropertiesCard extends StatefulWidget {
  final ProjectDefaults defaults;
  final List<CalculationRule> workshopRules;
  final ValueChanged<ProjectDefaults> onChanged;
  final bool initiallyExpanded;

  const ProjectGeneralPropertiesCard({
    super.key,
    required this.defaults,
    required this.workshopRules,
    required this.onChanged,
    this.initiallyExpanded = true,
  });

  static const colorOptions = [
    (value: 'white', label: 'أبيض'),
    (value: 'black', label: 'أسود مطفي'),
    (value: 'champagne', label: 'شامبين'),
    (value: 'bronze', label: 'برونز'),
    (value: 'grey', label: 'رمادي (أنتراسيت)'),
    (value: 'wood', label: 'خشبي'),
  ];

  static const glassTypeOptions = [
    (value: 'clear', label: 'شفاف'),
    (value: 'frosted', label: 'مثلج (Frosted)'),
    (value: 'reflective', label: 'عاكس (Reflective)'),
    (value: 'smoked', label: 'مدخن (فيميه)'),
  ];

  static const glassThicknessOptions = [
    (value: 4.0, label: '4 ملم'),
    (value: 6.0, label: '6 ملم'),
    (value: 8.0, label: '8 ملم'),
    (value: 10.0, label: '10 ملم'),
    (value: 18.0, label: '18 ملم (دبل)'),
    (value: 24.0, label: '24 ملم (دبل)'),
  ];

  @override
  State<ProjectGeneralPropertiesCard> createState() =>
      _ProjectGeneralPropertiesCardState();
}

class _ProjectGeneralPropertiesCardState
    extends State<ProjectGeneralPropertiesCard> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  String _colorLabel(String value) {
    return ProjectGeneralPropertiesCard.colorOptions
            .where((c) => c.value == value)
            .firstOrNull
            ?.label ??
        'أبيض';
  }

  String _glassLabel(String value) {
    return ProjectGeneralPropertiesCard.glassTypeOptions
            .where((g) => g.value == value)
            .firstOrNull
            ?.label ??
        'شفاف';
  }

  String _thicknessLabel(double value) {
    return ProjectGeneralPropertiesCard.glassThicknessOptions
            .where((t) => t.value == value)
            .firstOrNull
            ?.label ??
        '${value.toInt()} ملم';
  }

  void _openDeductionsSheet(BuildContext context) {
    final defaults = widget.defaults;
    final systemRules = widget.workshopRules
        .where(
          (r) =>
              r.profileSystemId == defaults.profileSystemId &&
              r.matchesItemType('window') &&
              !r.isAccessoryRule,
        )
        .toList();
    final effectiveBase = systemRules.isNotEmpty
        ? systemRules
        : SeedRules.getSystem2000BeadedRules();
    ProjectDeductionsSheet.show(
      context: context,
      title: 'تعديل التخسيمات / استرجاع الافتراضي (للمشروع)',
      subtitle:
          'تطبق هذه التخسيمات تلقائياً على جميع عناصر المشروع ما لم يتم تخصيص عنصر بعينه.',
      baseRules: effectiveBase,
      currentOverrides: defaults.ruleOverrides,
      onSave: (newOverrides) async {
        widget.onChanged(defaults.copyWith(ruleOverrides: newOverrides));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.darkCard : Colors.white;
    final borderColor = isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0);
    final labelColor = isDark ? AppColors.slate300 : const Color(0xFF475569);
    final defaults = widget.defaults;

    final glazingLabel = defaults.glazingMode == 'single' ? 'مفرد' : 'دبل';
    final colorLabel = _colorLabel(defaults.color);
    final glassLabel = _glassLabel(defaults.glassType);
    final thicknessLabel = _thicknessLabel(defaults.glassThicknessMm);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isExpanded
                ? AppColors.amberPrimary.withValues(alpha: 0.45)
                : borderColor,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Always-visible Compact Header + Summary Pills
            InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: AppColors.amberPrimary.withValues(
                              alpha: 0.14,
                            ),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.tune_rounded,
                            size: 17,
                            color: AppColors.amberLight,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'الخصائص العامة للمشروع',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              Text(
                                _isExpanded
                                    ? 'تُطبّق تلقائياً على جميع عناصر المشروع'
                                    : 'اضغط لتعديل اللون أو الزجاج أو التخسيمات',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? AppColors.slate400
                                      : AppColors.slate500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AnimatedRotation(
                          turns: _isExpanded ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: isDark
                                ? AppColors.slate300
                                : AppColors.slate600,
                          ),
                        ),
                      ],
                    ),
                    if (!_isExpanded) ...[
                      const SizedBox(height: 9),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _SummaryPill(label: glazingLabel, isDark: isDark),
                          _SummaryPill(label: colorLabel, isDark: isDark),
                          _SummaryPill(
                            label: '$glassLabel · $thicknessLabel',
                            isDark: isDark,
                          ),
                          if (defaults.hasGasket)
                            _SummaryPill(
                              label: 'مع كوتشوك',
                              isDark: isDark,
                              accent: AppColors.glassBlueLight,
                            ),
                          if (defaults.hasRuleOverrides)
                            _SummaryPill(
                              label:
                                  'تخسيمات مخصصة (${defaults.ruleOverrides.length})',
                              isDark: isDark,
                              accent: AppColors.amberLight,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Smoothly Expandable Settings Body
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _isExpanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Divider(
                            height: 16,
                            color: borderColor.withValues(alpha: 0.7),
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: _LabeledDropdown<String>(
                                  label: 'ألمنيوم الورشة',
                                  labelColor: labelColor,
                                  value: defaults.glazingMode == 'single'
                                      ? 'single'
                                      : 'double',
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'double',
                                      child: Text('دبل'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'single',
                                      child: Text('عادي (مفرد)'),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      widget.onChanged(
                                        defaults.copyWith(glazingMode: val),
                                      );
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _LabeledDropdown<String>(
                                  label: 'لون الوحدات الافتراضي',
                                  labelColor: labelColor,
                                  value: ProjectGeneralPropertiesCard
                                          .colorOptions
                                          .any((c) => c.value == defaults.color)
                                      ? defaults.color
                                      : 'white',
                                  items: ProjectGeneralPropertiesCard
                                      .colorOptions
                                      .map(
                                        (c) => DropdownMenuItem(
                                          value: c.value,
                                          child: Text(c.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      widget.onChanged(
                                        defaults.copyWith(color: val),
                                      );
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _LabeledDropdown<String>(
                                  label: 'نوع زجاج المشروع',
                                  labelColor: labelColor,
                                  value: ProjectGeneralPropertiesCard
                                          .glassTypeOptions
                                          .any(
                                            (g) => g.value == defaults.glassType,
                                          )
                                      ? defaults.glassType
                                      : 'clear',
                                  items: ProjectGeneralPropertiesCard
                                      .glassTypeOptions
                                      .map(
                                        (g) => DropdownMenuItem(
                                          value: g.value,
                                          child: Text(g.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      widget.onChanged(
                                        defaults.copyWith(glassType: val),
                                      );
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _LabeledDropdown<double>(
                                  label: 'سماكة زجاج المشروع',
                                  labelColor: labelColor,
                                  value: ProjectGeneralPropertiesCard
                                          .glassThicknessOptions
                                          .any(
                                            (t) =>
                                                t.value ==
                                                defaults.glassThicknessMm,
                                          )
                                      ? defaults.glassThicknessMm
                                      : 6.0,
                                  items: ProjectGeneralPropertiesCard
                                      .glassThicknessOptions
                                      .map(
                                        (t) => DropdownMenuItem(
                                          value: t.value,
                                          child: Text(t.label),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      widget.onChanged(
                                        defaults.copyWith(
                                          glassThicknessMm: val,
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _LabeledDropdown<bool>(
                            label: 'الزبون يدك كوتشوك الزجاج',
                            labelColor: labelColor,
                            value: defaults.hasGasket,
                            items: const [
                              DropdownMenuItem(
                                value: false,
                                child: Text('لا · لا تضف الكوتشوك للطلبية'),
                              ),
                              DropdownMenuItem(
                                value: true,
                                child: Text('نعم · أضف الكوتشوك للطلبية'),
                              ),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                widget.onChanged(
                                  defaults.copyWith(hasGasket: val),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: defaults.hasRuleOverrides
                                  ? AppColors.amberLight
                                  : (isDark
                                        ? AppColors.slate200
                                        : AppColors.slate800),
                              side: BorderSide(
                                color: defaults.hasRuleOverrides
                                    ? AppColors.amberLight
                                    : borderColor,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.straighten_rounded, size: 17),
                            label: Text(
                              defaults.hasRuleOverrides
                                  ? 'تعديل التخسيمات للمشروع (مخصص: ${defaults.ruleOverrides.length})'
                                  : 'تعديل التخسيمات / استرجاع الافتراضي',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                            onPressed: () => _openDeductionsSheet(context),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({
    required this.label,
    required this.isDark,
    this.accent,
  });

  final String label;
  final bool isDark;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final bg = accent != null
        ? accent!.withValues(alpha: 0.14)
        : (isDark ? AppColors.darkSurface : AppColors.lightCard);
    final fg = accent ?? (isDark ? AppColors.slate200 : AppColors.slate700);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _LabeledDropdown<T> extends StatelessWidget {
  final String label;
  final Color labelColor;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _LabeledDropdown({
    required this.label,
    required this.labelColor,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: labelColor,
          ),
        ),
        const SizedBox(height: 5),
        DropdownButtonFormField<T>(
          isExpanded: true,
          initialValue: value,
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          ),
          items: items,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
