import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maqyas_engine/maqyas_engine.dart';
import 'package:meqyas/app/theme/app_colors.dart';
import 'package:meqyas/core/widgets/motion/staggered_entrance.dart';
import 'package:meqyas/features/auth/presentation/controllers/auth_controller.dart';

import '../../../../features/item_types/data/item_types_repository.dart';
import '../../../../features/item_types/domain/item_type_model.dart';
import '../../../../features/rules/data/rules_repository.dart';
import '../../data/projects_repository.dart';
import '../../domain/models/project.dart';
import '../../domain/models/project_unit.dart';
import '../widgets/project_deductions_sheet.dart';
import '../widgets/project_general_properties_card.dart';
import '../widgets/project_stepper_bar.dart';
import '../widgets/unit_accessories_mesh_section.dart';

final projectDetailProvider = StreamProvider.autoDispose
    .family<Project?, ({String workshopId, String projectId})>((ref, arg) {
      final repo = ref.watch(projectsRepositoryProvider);
      return repo.watchProject(arg.workshopId, arg.projectId);
    });

final projectUnitsProvider = StreamProvider.autoDispose
    .family<List<ProjectUnit>, ({String workshopId, String projectId})>((
      ref,
      arg,
    ) {
      final repo = ref.watch(projectsRepositoryProvider);
      return repo.watchUnits(arg.workshopId, arg.projectId);
    });

class ProjectDetailScreen extends ConsumerStatefulWidget {
  final String projectId;
  final String? initialWorkshopId;

  const ProjectDetailScreen({
    super.key,
    required this.projectId,
    this.initialWorkshopId,
  });

  @override
  ConsumerState<ProjectDetailScreen> createState() =>
      _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends ConsumerState<ProjectDetailScreen> {
  Future<void> _addNewItemOfType({
    required String workshopId,
    required String unitType,
    String? customTypeLabelAr,
    String? preferredProfileSystemId,
    bool hasScreenByDefault = true,
    required ProjectDefaults defaults,
    required List<ProjectUnit> existingUnits,
  }) async {
    if (workshopId.isEmpty) return;
    final nextName = ProjectUnit.nextAutoName(
      unitType,
      existingUnits,
      customTypeLabelAr: customTypeLabelAr,
    );
    final resolvedProfileSystemId =
        (preferredProfileSystemId != null &&
            preferredProfileSystemId.isNotEmpty)
        ? preferredProfileSystemId
        : defaults.profileSystemId;
    final initialOverrides = <String, dynamic>{
      if (resolvedProfileSystemId != defaults.profileSystemId)
        'profileSystemId': resolvedProfileSystemId,
    };
    final newUnit = ProjectUnit(
      id: '',
      projectId: widget.projectId,
      name: nextName,
      location: '',
      widthCm: 0.0,
      heightCm: 0.0,
      quantity: 1,
      unitType: unitType,
      hasScreen: hasScreenByDefault,
      screenCount: hasScreenByDefault ? 1 : 0,
      glazingMode: defaults.glazingMode,
      profileSystemId: resolvedProfileSystemId,
      color: defaults.color,
      glassType: defaults.glassType,
      glassThicknessMm: defaults.glassThicknessMm,
      hasGasket: defaults.hasGasket,
      overrides: initialOverrides,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
    await ref.read(projectsRepositoryProvider).saveUnit(workshopId, newUnit);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final currentUser = ref.watch(currentUserProvider).value;
    final ownerUid = currentUser?.uid ?? '';
    final workshops = ref.watch(ownerWorkshopsProvider(ownerUid)).value ?? [];
    final activeId = ref.watch(activeWorkshopIdProvider);

    final workshopId =
        widget.initialWorkshopId ??
        activeId ??
        (workshops.isNotEmpty
            ? workshops.first.id
            : (currentUser?.workshopId ?? ''));

    final query = (workshopId: workshopId, projectId: widget.projectId);
    final projectAsync = ref.watch(projectDetailProvider(query));
    final unitsAsync = ref.watch(projectUnitsProvider(query));
    final units = unitsAsync.value ?? const <ProjectUnit>[];

    return Scaffold(
      appBar: AppBar(
        title: projectAsync.when(
          data: (p) => Text(p?.name ?? 'تفاصيل المشروع'),
          loading: () => const Text('جاري التحميل...'),
          error: (_, _) => const Text('المشروع'),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: ProjectStepperBar(
            projectId: widget.projectId,
            workshopId: workshopId,
            activeStep: 1,
          ),
        ),
      ),
      body: unitsAsync.when(
        data: (loadedUnits) {
          return _buildStep1Content(
            context,
            loadedUnits,
            workshopId,
            isDark,
            projectAsync.value,
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('خطأ في تحميل العناصر: $err')),
      ),
      bottomNavigationBar: units.isNotEmpty
          ? _buildStickyBottomBar(context, units, workshopId, isDark)
          : null,
    );
  }

  Widget _buildStickyBottomBar(
    BuildContext context,
    List<ProjectUnit> units,
    String workshopId,
    bool isDark,
  ) {
    final incompleteCount =
        units.where((u) => u.widthCm <= 0 || u.heightCm <= 0).length;
    final totalPieces = units.fold<int>(0, (sum, u) => sum + u.quantity);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          border: Border(
            top: BorderSide(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$totalPieces وحدة في المشروع',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      incompleteCount > 0
                          ? '$incompleteCount عنصر بانتظار إدخال القياس'
                          : 'جميع القياسات جاهزة للمراجعة',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: incompleteCount > 0
                            ? AppColors.amberLight
                            : AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.amberPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                icon: const Icon(Icons.fact_check_rounded, size: 18),
                label: const Text(
                  'مراجعة البضاعة',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                ),
                onPressed: () {
                  context.push(
                    '/dashboard/owner/projects/${widget.projectId}/requirements?workshopId=$workshopId',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1Content(
    BuildContext context,
    List<ProjectUnit> units,
    String workshopId,
    bool isDark,
    Project? project,
  ) {
    final theme = Theme.of(context);
    final effectiveRules =
        ref.watch(effectiveRulesProvider(workshopId)).value ??
        SeedRules.getSystem2000BeadedRules();
    final defaults = project?.defaults ?? const ProjectDefaults();
    final selectableItemTypes =
        ref.watch(activeItemTypesProvider).value ?? ItemTypeModel.defaults;
    final allItemTypes =
        ref.watch(allItemTypesProvider).value ?? ItemTypeModel.defaults;
    final itemTypeMap = {for (final t in allItemTypes) t.code: t};

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            // 1. Collapsible General Project Properties Card
            ProjectGeneralPropertiesCard(
              key: ValueKey('props_${units.isEmpty}'),
              defaults: defaults,
              workshopRules: effectiveRules,
              initiallyExpanded: units.isEmpty,
              onChanged: (updatedDefaults) {
                ref
                    .read(projectsRepositoryProvider)
                    .updateProjectDefaults(
                      workshopId,
                      widget.projectId,
                      updatedDefaults,
                    );
              },
            ),

            const SizedBox(height: 16),

            // 2. Section Header + Dynamic Add Item Dropdown
            Directionality(
              textDirection: TextDirection.rtl,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'عناصر المشروع (${units.length})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (units.isNotEmpty)
                          Text(
                            'أدخل العرض والارتفاع لكل عنصر — الحفظ تلقائي',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: isDark
                                  ? AppColors.slate400
                                  : AppColors.slate500,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<ItemTypeModel>(
                    tooltip: 'اختيار نوع العنصر لإضافته',
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    onSelected: (selectedType) {
                      final preferredSystem =
                          selectedType.allowedProfileSystemIds.isNotEmpty &&
                              !selectedType.supportsProfileSystem(
                                defaults.profileSystemId,
                              )
                          ? selectedType.allowedProfileSystemIds.first
                          : null;
                      _addNewItemOfType(
                        workshopId: workshopId,
                        unitType: selectedType.code,
                        customTypeLabelAr: selectedType.nameArabic,
                        preferredProfileSystemId: preferredSystem,
                        hasScreenByDefault: selectedType.visibleFields.contains(
                          'hasScreen',
                        ),
                        defaults: defaults,
                        existingUnits: units,
                      );
                    },
                    itemBuilder: (context) => selectableItemTypes
                        .map(
                          (itemType) => PopupMenuItem<ItemTypeModel>(
                            value: itemType,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  itemType.iconData,
                                  size: 18,
                                  color: AppColors.amberLight,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  'إضافة ${itemType.nameArabic}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.amberPrimary,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded, size: 19, color: Colors.white),
                          SizedBox(width: 5),
                          Text(
                            'إضافة عنصر',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                          SizedBox(width: 3),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // 3. Empty State or Staggered Unit Cards
            if (units.isEmpty)
              StaggeredEntrance(
                index: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 34,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark
                          ? AppColors.darkBorder
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.amberPrimary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.straighten_rounded,
                          size: 36,
                          color: AppColors.amberLight,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'لا توجد عناصر مضافة في هذا المشروع بعد',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'اضغط «+ إضافة عنصر» بالأعلى لاختيار نوع العنصر (شباك، واجهة، باب...) وإدخال قياساته.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.slate400,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              for (var i = 0; i < units.length; i++)
                StaggeredEntrance(
                  key: ValueKey('stagger_${units[i].id}'),
                  index: i,
                  child: _ProjectUnitInlineCard(
                    key: ValueKey(units[i].id),
                    unit: units[i],
                    itemType: itemTypeMap[units[i].unitType],
                    workshopId: workshopId,
                    defaults: defaults,
                    workshopRules: effectiveRules,
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

/// Zero-overflow, thumb-friendly inline editable item card for Step 1 ("1 · القياسات").
class _ProjectUnitInlineCard extends ConsumerStatefulWidget {
  final ProjectUnit unit;
  final ItemTypeModel? itemType;
  final String workshopId;
  final ProjectDefaults defaults;
  final List<CalculationRule> workshopRules;

  const _ProjectUnitInlineCard({
    super.key,
    required this.unit,
    required this.itemType,
    required this.workshopId,
    required this.defaults,
    required this.workshopRules,
  });

  @override
  ConsumerState<_ProjectUnitInlineCard> createState() =>
      _ProjectUnitInlineCardState();
}

class _ProjectUnitInlineCardState
    extends ConsumerState<_ProjectUnitInlineCard> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _widthCtrl;
  late final TextEditingController _heightCtrl;
  late final TextEditingController _locationCtrl;
  late final FocusNode _widthFocus;
  late final FocusNode _heightFocus;
  late final ProjectsRepository _projectsRepo;
  Timer? _saveDebounce;
  ProjectUnit? _pendingSaveUnit;
  bool _showCustomProperties = false;

  @override
  void initState() {
    super.initState();
    _projectsRepo = ref.read(projectsRepositoryProvider);
    _nameCtrl = TextEditingController(text: widget.unit.name);
    _widthCtrl = TextEditingController(text: _formatDim(widget.unit.widthCm));
    _heightCtrl = TextEditingController(text: _formatDim(widget.unit.heightCm));
    _locationCtrl = TextEditingController(text: widget.unit.location);
    _widthFocus = FocusNode()..addListener(_onDimFocusChanged);
    _heightFocus = FocusNode()..addListener(_onDimFocusChanged);
  }

  void _onDimFocusChanged() {
    if (!_widthFocus.hasFocus && !_heightFocus.hasFocus) {
      _flushPendingSave();
    }
  }

  @override
  void didUpdateWidget(covariant _ProjectUnitInlineCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.unit.name != widget.unit.name &&
        _nameCtrl.text != widget.unit.name) {
      _nameCtrl.text = widget.unit.name;
    }
    if (!_widthFocus.hasFocus) {
      final currentW = double.tryParse(_widthCtrl.text) ?? 0.0;
      if ((currentW - widget.unit.widthCm).abs() > 0.001) {
        _widthCtrl.text = _formatDim(widget.unit.widthCm);
      }
    }
    if (!_heightFocus.hasFocus) {
      final currentH = double.tryParse(_heightCtrl.text) ?? 0.0;
      if ((currentH - widget.unit.heightCm).abs() > 0.001) {
        _heightCtrl.text = _formatDim(widget.unit.heightCm);
      }
    }
  }

  static String _formatDim(double val) {
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(1);
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    _flushPendingSave();
    _widthFocus.removeListener(_onDimFocusChanged);
    _heightFocus.removeListener(_onDimFocusChanged);
    _widthFocus.dispose();
    _heightFocus.dispose();
    _nameCtrl.dispose();
    _widthCtrl.dispose();
    _heightCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  void _scheduleSaveUnit(ProjectUnit updated) {
    _pendingSaveUnit = updated;
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 450), () {
      _flushPendingSave();
    });
  }

  void _flushPendingSave() {
    _saveDebounce?.cancel();
    _saveDebounce = null;
    final pending = _pendingSaveUnit;
    _pendingSaveUnit = null;
    if (pending != null) {
      _saveUpdatedUnit(pending);
    }
  }

  Future<void> _saveUpdatedUnit(ProjectUnit updated) async {
    await _projectsRepo.saveUnit(
      widget.workshopId,
      updated.copyWith(updatedAt: DateTime.now()),
    );
  }

  Future<void> _setFieldOverride(
    String key,
    dynamic value,
    dynamic defaultVal,
  ) async {
    final nextOverrides = Map<String, dynamic>.from(widget.unit.overrides);
    if (value == defaultVal) {
      nextOverrides.remove(key);
    } else {
      nextOverrides[key] = value;
    }
    await _saveUpdatedUnit(widget.unit.copyWith(overrides: nextOverrides));
  }

  Future<void> _resetSingleField(String key) async {
    final nextOverrides = Map<String, dynamic>.from(widget.unit.overrides)
      ..remove(key);
    await _saveUpdatedUnit(widget.unit.copyWith(overrides: nextOverrides));
  }

  Future<void> _resetAllToDefaults() async {
    final d = widget.defaults;
    final it = widget.itemType;
    final preferredSystem =
        (it != null &&
            it.allowedProfileSystemIds.isNotEmpty &&
            !it.supportsProfileSystem(d.profileSystemId))
        ? it.allowedProfileSystemIds.first
        : d.profileSystemId;
    final nextOverrides = <String, dynamic>{
      if (preferredSystem != d.profileSystemId)
        'profileSystemId': preferredSystem,
    };
    await _saveUpdatedUnit(
      widget.unit.copyWith(
        overrides: nextOverrides,
        glazingMode: d.glazingMode,
        profileSystemId: preferredSystem,
        color: d.color,
        glassType: d.glassType,
        glassThicknessMm: d.glassThicknessMm,
        hasGasket: d.hasGasket,
      ),
    );
  }

  List<ProfileSystemInfo> _resolveProfileSystemOptions(
    List<ProfileSystemInfo> allSystems,
    String effProfileSystemId,
  ) {
    final byId = <String, ProfileSystemInfo>{
      for (final s in allSystems) s.id: s,
    };
    // Ensure built-in defaults are always known
    byId.putIfAbsent(
      'system_2000_beaded',
      () => const ProfileSystemInfo(
        id: 'system_2000_beaded',
        nameArabic: 'نظام 2000 بحاجب (دبل)',
      ),
    );
    byId.putIfAbsent(
      'system_2000_single',
      () => const ProfileSystemInfo(
        id: 'system_2000_single',
        nameArabic: 'نظام 2000 مفرد',
      ),
    );
    // Include any profile systems referenced by this item type or its rules
    final it = widget.itemType;
    if (it != null) {
      for (final id in it.allowedProfileSystemIds) {
        if (id != '*' && id.trim().isNotEmpty) {
          byId.putIfAbsent(
            id,
            () => ProfileSystemInfo(id: id, nameArabic: id),
          );
        }
      }
    }
    for (final r in widget.workshopRules) {
      if (r.matchesItemType(widget.unit.unitType) &&
          r.profileSystemId != '*' &&
          r.profileSystemId.trim().isNotEmpty) {
        byId.putIfAbsent(
          r.profileSystemId,
          () => ProfileSystemInfo(
            id: r.profileSystemId,
            nameArabic: r.profileSystemId,
          ),
        );
      }
    }
    if (effProfileSystemId.trim().isNotEmpty) {
      byId.putIfAbsent(
        effProfileSystemId,
        () => ProfileSystemInfo(
          id: effProfileSystemId,
          nameArabic: effProfileSystemId,
        ),
      );
    }

    final allowed = it?.allowedProfileSystemIds ?? const <String>[];
    final hasRestriction =
        allowed.isNotEmpty && !allowed.contains('*');
    final options = byId.values.where((s) {
      if (!s.active && s.id != effProfileSystemId) return false;
      if (hasRestriction) {
        return allowed.contains(s.id) || s.id == effProfileSystemId;
      }
      return true;
    }).toList();
    return options;
  }

  void _openUnitDeductions(
    BuildContext context, {
    required List<ProfileSystemInfo> allSystems,
  }) {
    final u = widget.unit;
    final d = widget.defaults;
    final unitProfileSystemId = u.effectiveProfileSystemId(d);
    final systemLabel = allSystems
            .where((s) => s.id == unitProfileSystemId)
            .map((s) => s.nameArabic)
            .firstOrNull ??
        unitProfileSystemId;
    final projectEffectiveRules =
        ProjectUnit.resolveEffectiveRules(
          widget.workshopRules,
          projectDefaults: d,
        )
            .where(
              (r) =>
                  r.matchesProfileSystem(unitProfileSystemId) &&
                  r.matchesItemType(u.unitType) &&
                  !r.isAccessoryRule,
            )
            .toList();
    ProjectDeductionsSheet.show(
      context: context,
      title: 'تعديل التخسيمات لـ "${u.name}"',
      subtitle:
          'تطبق هذه التخسيمات على هذا العنصر فقط (النظام: $systemLabel)، ويمكنك استرجاع الافتراضي بضغطة زر.',
      baseRules: projectEffectiveRules,
      currentOverrides: u.unitRuleOverrides,
      onSave: (newOverrides) async {
        final nextOverrides = Map<String, dynamic>.from(u.overrides);
        if (newOverrides.isEmpty) {
          nextOverrides.remove('ruleOverrides');
        } else {
          nextOverrides['ruleOverrides'] = newOverrides;
        }
        await _saveUpdatedUnit(u.copyWith(overrides: nextOverrides));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final u = widget.unit;
    final d = widget.defaults;
    final isCustomized = u.hasAnyOverrides;
    final needsDimensions = u.widthCm <= 0 || u.heightCm <= 0;
    final isBuiltInWindowOrFacade =
        u.unitType == 'window' || u.unitType == 'facade';
    final showSashCount =
        widget.itemType?.visibleFields.contains('sashCount') ??
        isBuiltInWindowOrFacade;
    final showScreenField =
        widget.itemType?.visibleFields.contains('hasScreen') ??
        isBuiltInWindowOrFacade;

    final effGlazing = u.effectiveGlazingMode(d);
    final effProfileSystemId = u.effectiveProfileSystemId(d);
    final effColor = u.effectiveColor(d);
    final effGlass = u.effectiveGlassType(d);
    final effThick = u.effectiveGlassThicknessMm(d);
    final effGasket = u.effectiveHasGasket(d);

    final allProfileSystems =
        ref.watch(profileSystemsProvider).value ?? const <ProfileSystemInfo>[];
    final profileSystemOptions = _resolveProfileSystemOptions(
      allProfileSystems,
      effProfileSystemId,
    );
    final effProfileSystemLabel = profileSystemOptions
            .where((s) => s.id == effProfileSystemId)
            .map((s) => s.nameArabic)
            .firstOrNull ??
        effProfileSystemId;

    final borderColor = needsDimensions
        ? AppColors.amberLight.withValues(alpha: 0.55)
        : (isCustomized
              ? AppColors.glassBlueLight.withValues(alpha: 0.55)
              : (isDark ? AppColors.darkBorder : const Color(0xFFE2E8F0)));

    final itemIcon =
        widget.itemType?.iconData ??
        (u.unitType == 'facade'
            ? Icons.view_column_rounded
            : Icons.window_rounded);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: needsDimensions || isCustomized ? 1.3 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header Row (Zero Overflow on any screen width) ──────────
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: (needsDimensions
                            ? AppColors.amberLight
                            : AppColors.glassBlueLight)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    itemIcon,
                    size: 20,
                    color: needsDimensions
                        ? AppColors.amberLight
                        : AppColors.glassBlueLight,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        u.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _MiniStatusTag(
                            label: isCustomized ? 'مخصص' : 'افتراضي المشروع',
                            color: isCustomized
                                ? AppColors.accentText(isDark)
                                : AppColors.slate400,
                          ),
                          if (effProfileSystemId != d.profileSystemId)
                            _MiniStatusTag(
                              label: effProfileSystemLabel,
                              color: AppColors.glassBlueLight,
                            ),
                          if (needsDimensions)
                            const _MiniStatusTag(
                              label: 'أدخل القياس',
                              color: AppColors.amberLight,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'خيارات العنصر',
                  padding: EdgeInsets.zero,
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    color: isDark ? AppColors.slate300 : AppColors.slate600,
                  ),
                  onSelected: (action) async {
                    if (action == 'customize') {
                      setState(
                        () => _showCustomProperties = !_showCustomProperties,
                      );
                    } else if (action == 'deductions') {
                      _openUnitDeductions(
                        context,
                        allSystems: profileSystemOptions,
                      );
                    } else if (action == 'reset') {
                      await _resetAllToDefaults();
                    } else if (action == 'delete') {
                      await ref
                          .read(projectsRepositoryProvider)
                          .deleteUnit(widget.workshopId, u.projectId, u.id);
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'customize',
                      child: Row(
                        children: [
                          const Icon(Icons.tune_rounded, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            _showCustomProperties
                                ? 'إخفاء الخصائص'
                                : 'تخصيص الخصائص',
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'deductions',
                      child: Row(
                        children: [
                          Icon(
                            Icons.straighten_rounded,
                            size: 18,
                            color: AppColors.amberLight,
                          ),
                          SizedBox(width: 8),
                          Text('تعديل التخسيمات'),
                        ],
                      ),
                    ),
                    if (isCustomized)
                      const PopupMenuItem(
                        value: 'reset',
                        child: Row(
                          children: [
                            Icon(
                              Icons.restore_rounded,
                              size: 18,
                              color: AppColors.glassBlueLight,
                            ),
                            SizedBox(width: 8),
                            Text('استرجاع الافتراضي'),
                          ],
                        ),
                      ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.error,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'حذف العنصر',
                            style: TextStyle(color: AppColors.error),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Responsive Thumb-Friendly Dimensions Section ────────────
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 520;

                final widthField = TextField(
                  controller: _widthCtrl,
                  focusNode: _widthFocus,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onTap: () {
                    if (_widthCtrl.text == '0') {
                      _widthCtrl.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: _widthCtrl.text.length,
                      );
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'العرض',
                    suffixText: 'سم',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    enabledBorder: u.widthCm <= 0
                        ? OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: AppColors.amberLight.withValues(alpha: 0.6),
                            ),
                          )
                        : null,
                  ),
                  onChanged: (val) {
                    final w = double.tryParse(val.trim());
                    if (w != null && w >= 0) {
                      final base = _pendingSaveUnit ?? u;
                      _scheduleSaveUnit(base.copyWith(widthCm: w));
                    }
                  },
                  onEditingComplete: _flushPendingSave,
                );

                final heightField = TextField(
                  controller: _heightCtrl,
                  focusNode: _heightFocus,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onTap: () {
                    if (_heightCtrl.text == '0') {
                      _heightCtrl.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: _heightCtrl.text.length,
                      );
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'الارتفاع',
                    suffixText: 'سم',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    enabledBorder: u.heightCm <= 0
                        ? OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: AppColors.amberLight.withValues(alpha: 0.6),
                            ),
                          )
                        : null,
                  ),
                  onChanged: (val) {
                    final h = double.tryParse(val.trim());
                    if (h != null && h >= 0) {
                      final base = _pendingSaveUnit ?? u;
                      _scheduleSaveUnit(base.copyWith(heightCm: h));
                    }
                  },
                  onEditingComplete: _flushPendingSave,
                );

                final qtyStepper = _CompactQuantityStepper(
                  label: 'العدد',
                  value: u.quantity,
                  isDark: isDark,
                  onChanged: (q) => _saveUpdatedUnit(u.copyWith(quantity: q)),
                );

                final sashField = DropdownButtonFormField<int>(
                  isExpanded: true,
                  initialValue: [2, 3, 4].contains(u.sashCount)
                      ? u.sashCount
                      : 2,
                  decoration: const InputDecoration(
                    labelText: 'عدد الدرف',
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 11,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 2, child: Text('2 درفة')),
                    DropdownMenuItem(value: 3, child: Text('3 درف')),
                    DropdownMenuItem(value: 4, child: Text('4 درف')),
                  ],
                  onChanged: (s) {
                    if (s != null) {
                      _saveUpdatedUnit(u.copyWith(sashCount: s));
                    }
                  },
                );

                if (isWide) {
                  return Row(
                    children: [
                      Expanded(flex: 3, child: widthField),
                      const SizedBox(width: 8),
                      Expanded(flex: 3, child: heightField),
                      const SizedBox(width: 8),
                      Expanded(flex: 3, child: qtyStepper),
                      if (showSashCount) ...[
                        const SizedBox(width: 8),
                        Expanded(flex: 2, child: sashField),
                      ],
                    ],
                  );
                }

                // Mobile 2x2 clean grid — generous tap targets, zero squeezing
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: widthField),
                        const SizedBox(width: 10),
                        Expanded(child: heightField),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: qtyStepper),
                        if (showSashCount) ...[
                          const SizedBox(width: 10),
                          Expanded(child: sashField),
                        ],
                      ],
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 10),

            // ── Subtle Expand/Collapse Footer Bar ───────────────────────
            InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => setState(
                () => _showCustomProperties = !_showCustomProperties,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkSurface.withValues(alpha: 0.7)
                      : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.tune_rounded,
                      size: 15,
                      color: isCustomized
                          ? AppColors.amberLight
                          : (isDark ? AppColors.slate400 : AppColors.slate600),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        _showCustomProperties
                            ? 'إخفاء خيارات التخصيص'
                            : 'تخصيص الخصائص والتخسيمات',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isCustomized
                              ? AppColors.amberLight
                              : (isDark
                                    ? AppColors.slate300
                                    : AppColors.slate700),
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _showCustomProperties ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: isDark ? AppColors.slate400 : AppColors.slate600,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Smoothly Animated Per-Item Customization Section ────────
            AnimatedSize(
              duration: const Duration(milliseconds: 230),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: _showCustomProperties
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 12),
                        // Dynamic Profile System selector (built-in + custom Admin systems)
                        _InlineOverrideDropdown<String>(
                          label: 'نظام البروفيل',
                          isOverridden:
                              u.isFieldOverridden('profileSystemId') ||
                              effProfileSystemId != d.profileSystemId,
                          onReset: () async {
                            final nextOverrides =
                                Map<String, dynamic>.from(u.overrides)
                                  ..remove('profileSystemId');
                            await _saveUpdatedUnit(
                              u.copyWith(
                                overrides: nextOverrides,
                                profileSystemId: d.profileSystemId,
                              ),
                            );
                          },
                          value: effProfileSystemId,
                          items: profileSystemOptions
                              .map(
                                (s) => DropdownMenuItem<String>(
                                  value: s.id,
                                  child: Text(
                                    s.nameArabic,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (val) async {
                            if (val == null) return;
                            final nextOverrides =
                                Map<String, dynamic>.from(u.overrides);
                            if (val == d.profileSystemId) {
                              nextOverrides.remove('profileSystemId');
                            } else {
                              nextOverrides['profileSystemId'] = val;
                            }
                            await _saveUpdatedUnit(
                              u.copyWith(
                                overrides: nextOverrides,
                                profileSystemId: val,
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _InlineOverrideDropdown<String>(
                                label: 'ألمنيوم العنصر',
                                isOverridden: u.isFieldOverridden(
                                  'glazingMode',
                                ),
                                onReset: () => _resetSingleField('glazingMode'),
                                value: effGlazing == 'single'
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
                                    _setFieldOverride(
                                      'glazingMode',
                                      val,
                                      d.glazingMode,
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _InlineOverrideDropdown<String>(
                                label: 'لون العنصر',
                                isOverridden: u.isFieldOverridden('color'),
                                onReset: () => _resetSingleField('color'),
                                value:
                                    ProjectGeneralPropertiesCard.colorOptions
                                        .any((c) => c.value == effColor)
                                    ? effColor
                                    : 'white',
                                items: ProjectGeneralPropertiesCard.colorOptions
                                    .map(
                                      (c) => DropdownMenuItem(
                                        value: c.value,
                                        child: Text(c.label),
                                      ),
                                    )
                                    .toList(),
                                onChanged: (val) {
                                  if (val != null) {
                                    _setFieldOverride('color', val, d.color);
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
                              child: _InlineOverrideDropdown<String>(
                                label: 'نوع زجاج العنصر',
                                isOverridden: u.isFieldOverridden('glassType'),
                                onReset: () => _resetSingleField('glassType'),
                                value:
                                    ProjectGeneralPropertiesCard
                                        .glassTypeOptions
                                        .any((g) => g.value == effGlass)
                                    ? effGlass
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
                                    _setFieldOverride(
                                      'glassType',
                                      val,
                                      d.glassType,
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _InlineOverrideDropdown<double>(
                                label: 'سماكة زجاج العنصر',
                                isOverridden: u.isFieldOverridden(
                                  'glassThicknessMm',
                                ),
                                onReset: () =>
                                    _resetSingleField('glassThicknessMm'),
                                value:
                                    ProjectGeneralPropertiesCard
                                        .glassThicknessOptions
                                        .any((t) => t.value == effThick)
                                    ? effThick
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
                                    _setFieldOverride(
                                      'glassThicknessMm',
                                      val,
                                      d.glassThicknessMm,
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
                              child: _InlineOverrideDropdown<bool>(
                                label: 'كوتشوك الزجاج',
                                isOverridden: u.isFieldOverridden('hasGasket'),
                                onReset: () => _resetSingleField('hasGasket'),
                                value: effGasket,
                                items: const [
                                  DropdownMenuItem(
                                    value: false,
                                    child: Text('لا · لا تضف'),
                                  ),
                                  DropdownMenuItem(
                                    value: true,
                                    child: Text('نعم · أضف للطلبية'),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    _setFieldOverride(
                                      'hasGasket',
                                      val,
                                      d.hasGasket,
                                    );
                                  }
                                },
                              ),
                            ),
                            if (showScreenField) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: DropdownButtonFormField<bool>(
                                  isExpanded: true,
                                  initialValue: u.hasScreen,
                                  decoration: const InputDecoration(
                                    labelText: 'درفة منخل',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                  ),
                                  items: const [
                                    DropdownMenuItem(
                                      value: true,
                                      child: Text('مع منخل'),
                                    ),
                                    DropdownMenuItem(
                                      value: false,
                                      child: Text('بدون منخل'),
                                    ),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      _saveUpdatedUnit(
                                        u.copyWith(
                                          hasScreen: val,
                                          screenCount: val ? 1 : 0,
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (isBuiltInWindowOrFacade) ...[
                          const SizedBox(height: 12),
                          UnitAccessoriesAndMeshSection(
                            unit: u,
                            effectiveGlazingMode: effGlazing,
                            onUnitChanged: _saveUpdatedUnit,
                          ),
                        ],
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              icon: Icon(
                                Icons.straighten_rounded,
                                size: 16,
                                color: u.unitRuleOverrides.isNotEmpty
                                    ? AppColors.amberLight
                                    : null,
                              ),
                              label: Text(
                                u.unitRuleOverrides.isNotEmpty
                                    ? 'تعديل التخسيمات (مخصص: ${u.unitRuleOverrides.length})'
                                    : 'تعديل التخسيمات لهذا العنصر',
                                style: const TextStyle(fontSize: 12),
                              ),
                              onPressed: () => _openUnitDeductions(
                                context,
                                allSystems: profileSystemOptions,
                              ),
                            ),
                            if (isCustomized)
                              TextButton.icon(
                                onPressed: _resetAllToDefaults,
                                icon: const Icon(
                                  Icons.restore_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'استرجاع الافتراضي',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatusTag extends StatelessWidget {
  const _MiniStatusTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

/// Fast, thumb-friendly `− 1 +` quantity stepper for job-site daily use.
class _CompactQuantityStepper extends StatelessWidget {
  const _CompactQuantityStepper({
    required this.label,
    required this.value,
    required this.isDark,
    required this.onChanged,
  });

  final String label;
  final int value;
  final bool isDark;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.slate400 : AppColors.slate600,
              ),
            ),
          ),
          const Spacer(),
          _StepBtn(
            icon: Icons.remove_rounded,
            enabled: value > 1,
            onTap: () => onChanged(value - 1),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '$value',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                fontFamily: 'monospace',
              ),
            ),
          ),
          _StepBtn(
            icon: Icons.add_rounded,
            enabled: value < 99,
            onTap: () => onChanged(value + 1),
          ),
        ],
      ),
    );
  }
}

class _StepBtn extends StatelessWidget {
  const _StepBtn({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(7),
      onTap: enabled ? onTap : null,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: enabled
              ? AppColors.amberPrimary.withValues(alpha: 0.14)
              : (isDark ? AppColors.darkCard : AppColors.lightCard),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? AppColors.amberLight : AppColors.slate500,
        ),
      ),
    );
  }
}

class _InlineOverrideDropdown<T> extends StatelessWidget {
  final String label;
  final bool isOverridden;
  final VoidCallback onReset;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _InlineOverrideDropdown({
    required this.label,
    required this.isOverridden,
    required this.onReset,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isOverridden
                      ? AppColors.amberPrimary
                      : AppColors.slate400,
                ),
              ),
            ),
            if (isOverridden)
              InkWell(
                onTap: onReset,
                borderRadius: BorderRadius.circular(4),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.restore_rounded,
                        size: 12,
                        color: AppColors.amberPrimary,
                      ),
                      SizedBox(width: 2),
                      Text(
                        'افتراضي',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.amberPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        DropdownButtonFormField<T>(
          isExpanded: true,
          initialValue: value,
          decoration: InputDecoration(
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
            enabledBorder: isOverridden
                ? OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: AppColors.amberPrimary.withValues(alpha: 0.7),
                    ),
                  )
                : null,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
