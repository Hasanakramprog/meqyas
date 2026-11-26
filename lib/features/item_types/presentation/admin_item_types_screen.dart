import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:maqyas_engine/maqyas_engine.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/motion/animated_dialog.dart';
import '../../../core/widgets/motion/interactive_surface_card.dart';
import '../../../core/widgets/motion/staggered_entrance.dart';
import '../../rules/data/rules_repository.dart';
import '../data/item_types_repository.dart';
import '../domain/item_type_model.dart';

/// Admin screen for managing dynamic Item Types (`itemTypes` collection)
/// and linking each type directly to its cutting, glass, and accessory rules.
class AdminItemTypesScreen extends ConsumerWidget {
  const AdminItemTypesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final itemTypesAsync = ref.watch(allItemTypesProvider);
    final profileSystems =
        ref.watch(profileSystemsProvider).value ?? const <ProfileSystemInfo>[];
    final allRules = ref.watch(allAdminRulesProvider).value ?? const <CalculationRule>[];

    // Collect distinct known profile systems from Firestore `profileSystems`, rules, and item types
    final knownSystems = <String>{
      SeedRules.system2000Beaded,
      for (final p in profileSystems) p.id,
      ...allRules
          .map((r) => r.profileSystemId)
          .where((id) => id.isNotEmpty && id != '*'),
      for (final t in itemTypesAsync.value ?? const <ItemTypeModel>[])
        ...t.allowedProfileSystemIds.where((id) => id.isNotEmpty && id != '*'),
    }.toList()
      ..sort();

    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة أنواع العناصر (Item Types)'),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: ElevatedButton.icon(
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('نوع جديد'),
              onPressed: () => _openItemTypeDialog(
                context,
                ref,
                existing: null,
                nextOrder: (itemTypesAsync.value?.length ?? 2) + 1,
                knownSystems: knownSystems,
              ),
            ),
          ),
        ],
      ),
      body: itemTypesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('خطأ في تحميل أنواع العناصر: $err')),
        data: (itemTypes) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // Intro banner explaining the link to cutting & accessory rules
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.darkCard : AppColors.lightSurface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.amberLight.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.amberLight.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.widgets_rounded,
                            color: AppColors.amberLight,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'تحكّم كامل بأنواع العناصر وقواعدها',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14.5,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'أي نوع عنصر تضيفه هنا يظهر فوراً في قائمة «إضافة عنصر» لدى أصحاب الورش. اربط كل نوع بقواعد القص والزجاج والإكسسوارات الخاصة به.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark
                                      ? AppColors.slate400
                                      : AppColors.slate600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  for (var i = 0; i < itemTypes.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _ItemTypeAdminCard(
                        index: i,
                        itemType: itemTypes[i],
                        allRules: allRules,
                        onEdit: () => _openItemTypeDialog(
                          context,
                          ref,
                          existing: itemTypes[i],
                          nextOrder: itemTypes[i].sortOrder,
                          knownSystems: knownSystems,
                        ),
                        onToggleVisibility: () async {
                          final nextStatus =
                              itemTypes[i].isActive ? 'hidden' : 'active';
                          await ref
                              .read(itemTypesRepositoryProvider)
                              .setStatus(itemTypes[i], nextStatus);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  nextStatus == 'active'
                                      ? 'تم إظهار «${itemTypes[i].nameArabic}» للورش'
                                      : 'تم إخفاء «${itemTypes[i].nameArabic}» (المشاريع القديمة تبقى سليمة)',
                                ),
                              ),
                            );
                          }
                        },
                        onManageRules: () {
                          final linkedSystem =
                              itemTypes[i].allowedProfileSystemIds.isNotEmpty
                                  ? '&profileSystemId=${Uri.encodeQueryComponent(itemTypes[i].allowedProfileSystemIds.first)}'
                                  : '';
                          context.push(
                            '/dashboard/admin/rules?itemTypeId=${Uri.encodeQueryComponent(itemTypes[i].code)}$linkedSystem',
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _openItemTypeDialog(
    BuildContext context,
    WidgetRef ref, {
    required ItemTypeModel? existing,
    required int nextOrder,
    required List<String> knownSystems,
  }) async {
    final savedName = await showAnimatedAppDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ItemTypeEditorDialog(
        existing: existing,
        nextOrder: nextOrder,
        knownSystems: knownSystems,
      ),
    );
    if (savedName != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'تم إضافة «$savedName» بنجاح — يمكنك الآن ربط قواعد القص والإكسسوارات به'
                : 'تم تحديث «$savedName» بنجاح',
          ),
        ),
      );
    }
  }
}

class _ItemTypeEditorDialog extends ConsumerStatefulWidget {
  const _ItemTypeEditorDialog({
    required this.existing,
    required this.nextOrder,
    required this.knownSystems,
  });

  final ItemTypeModel? existing;
  final int nextOrder;
  final List<String> knownSystems;

  @override
  ConsumerState<_ItemTypeEditorDialog> createState() =>
      _ItemTypeEditorDialogState();
}

class _ItemTypeEditorDialogState extends ConsumerState<_ItemTypeEditorDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _codeCtrl;
  late final TextEditingController _orderCtrl;
  late final TextEditingController _newSystemCtrl;
  late String _selectedIcon;
  late Set<String> _selectedFields;
  late Set<String> _selectedSystems;
  late List<String> _availableSystems;
  bool _isSaving = false;
  String? _errorMsg;

  bool get _isNew => widget.existing == null;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.nameArabic ?? '');
    _codeCtrl = TextEditingController(text: widget.existing?.code ?? '');
    _orderCtrl = TextEditingController(
      text: (widget.existing?.sortOrder ?? widget.nextOrder).toString(),
    );
    _newSystemCtrl = TextEditingController();
    _selectedIcon = widget.existing?.icon ?? 'door';
    _selectedFields = Set<String>.from(
      widget.existing?.visibleFields ?? ItemTypeModel.defaultVisibleFields,
    );
    _selectedSystems = Set<String>.from(
      widget.existing?.allowedProfileSystemIds ?? const <String>[],
    );
    _availableSystems = <String>{
      ...widget.knownSystems,
      ..._selectedSystems,
    }.toList()
      ..sort();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _orderCtrl.dispose();
    _newSystemCtrl.dispose();
    super.dispose();
  }

  void _addCustomProfileSystem() {
    final raw = _newSystemCtrl.text.trim().toLowerCase().replaceAll(' ', '_');
    if (raw.isEmpty) return;
    if (!RegExp(r'^[a-z0-9_]+$').hasMatch(raw)) {
      setState(
        () => _errorMsg =
            'اسم نظام القطاع يجب أن يكون بأحرف إنجليزية وأرقام و _ فقط (مثال: system_4500_door).',
      );
      return;
    }
    setState(() {
      if (!_availableSystems.contains(raw)) {
        _availableSystems.add(raw);
      }
      _selectedSystems.add(raw);
      _newSystemCtrl.clear();
      _errorMsg = null;
    });
  }

  Future<void> _submit() async {
    final name = _nameCtrl.text.trim();
    final code = _codeCtrl.text.trim().toLowerCase();
    final order = int.tryParse(_orderCtrl.text.trim()) ?? widget.nextOrder;

    if (name.isEmpty) {
      setState(() => _errorMsg = 'يرجى إدخال الاسم بالعربية.');
      return;
    }
    if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(code)) {
      setState(
        () => _errorMsg =
            'الكود يجب أن يبدأ بحرف إنجليزي صغير ويحتوي فقط على أحرف إنجليزية صغيرة وأرقام و _ (مثال: hinged_door).',
      );
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });

    try {
      final repo = ref.read(itemTypesRepositoryProvider);
      for (final sysId in _selectedSystems) {
        await repo.ensureProfileSystem(id: sysId);
      }
      final model = ItemTypeModel(
        id: widget.existing?.id ?? code,
        code: code,
        nameArabic: name,
        icon: _selectedIcon,
        status: widget.existing?.status ?? 'active',
        sortOrder: order,
        visibleFields: _selectedFields.toList(),
        allowedProfileSystemIds: _selectedSystems.toList(),
      );
      await repo.saveItemType(model);
      if (mounted) {
        Navigator.of(context).pop(name);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMsg = 'فشل الحفظ: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.amberLight.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              ItemTypeModel.availableIcons[_selectedIcon] ??
                  Icons.architecture_rounded,
              color: AppColors.amberLight,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _isNew
                  ? 'إضافة نوع عنصر جديد'
                  : 'تعديل: ${widget.existing!.nameArabic}',
              style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'الاسم بالعربية *',
                        hintText: 'مثال: باب مفصلي، باب سحاب',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _codeCtrl,
                      enabled: _isNew,
                      decoration: const InputDecoration(
                        labelText: 'الكود (إنجليزي) *',
                        hintText: 'hinged_door',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<String>(
                      initialValue:
                          ItemTypeModel.availableIcons.containsKey(_selectedIcon)
                              ? _selectedIcon
                              : 'custom',
                      decoration: const InputDecoration(labelText: 'الأيقونة'),
                      items: ItemTypeModel.availableIcons.entries
                          .map(
                            (e) => DropdownMenuItem(
                              value: e.key,
                              child: Row(
                                children: [
                                  Icon(e.value, size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    ItemTypeModel.iconLabelsArabic[e.key] ??
                                        e.key,
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _selectedIcon = v);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 1,
                    child: TextField(
                      controller: _orderCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'الترتيب'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'الحقول الظاهرة للمستخدم عند إضافة هذا النوع:',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ItemTypeModel.allAvailableFields.map((field) {
                  final isChecked = _selectedFields.contains(field);
                  return FilterChip(
                    label: Text(
                      ItemTypeModel.fieldLabelsArabic[field] ?? field,
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: isChecked,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _selectedFields.add(field);
                        } else {
                          _selectedFields.remove(field);
                        }
                      });
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              const Text(
                'أنظمة الألمنيوم المرتبطة (اختر نظاماً موجوداً أو أضف نظاماً جديداً):',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text(
                      'كل الأنظمة (*)',
                      style: TextStyle(fontSize: 12),
                    ),
                    selected: _selectedSystems.isEmpty,
                    onSelected: (_) {
                      setState(() => _selectedSystems.clear());
                    },
                  ),
                  ..._availableSystems.map((sys) {
                    final selected = _selectedSystems.contains(sys);
                    return FilterChip(
                      label: Text(
                        sys,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontFamily: 'monospace',
                        ),
                      ),
                      selected: selected,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _selectedSystems.add(sys);
                          } else {
                            _selectedSystems.remove(sys);
                          }
                        });
                      },
                    );
                  }),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newSystemCtrl,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'إنشاء نظام قطاع جديد (اختياري)',
                        hintText: 'مثال: system_4500_door',
                      ),
                      onSubmitted: (_) => _addCustomProfileSystem(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: _addCustomProfileSystem,
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('إضافة نظام'),
                  ),
                ],
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMsg!,
                  style: const TextStyle(
                    color: AppColors.error,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
          child: const Text('إلغاء'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _submit,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(_isNew ? 'إضافة النوع' : 'حفظ التعديلات'),
        ),
      ],
    );
  }
}

class _ItemTypeAdminCard extends StatelessWidget {
  const _ItemTypeAdminCard({
    required this.index,
    required this.itemType,
    required this.allRules,
    required this.onEdit,
    required this.onToggleVisibility,
    required this.onManageRules,
  });

  final int index;
  final ItemTypeModel itemType;
  final List<CalculationRule> allRules;
  final VoidCallback onEdit;
  final VoidCallback onToggleVisibility;
  final VoidCallback onManageRules;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final matchingApproved = allRules
        .where((r) => r.isApproved && r.matchesItemType(itemType.code))
        .toList();
    final specificRulesCount = allRules
        .where((r) => r.isApproved && r.itemTypeId == itemType.code)
        .length;
    final cuttingCount =
        matchingApproved.where((r) => !r.isAccessoryRule).length;
    final accessoryCount =
        matchingApproved.where((r) => r.isAccessoryRule).length;

    final isCustomWithoutRules = itemType.code != 'window' &&
        itemType.code != 'facade' &&
        specificRulesCount == 0;

    return StaggeredEntrance(
      index: index,
      child: InteractiveSurfaceCard(
        accentColor: itemType.isActive ? AppColors.amberLight : AppColors.slate500,
        borderRadius: BorderRadius.circular(14),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: (itemType.isActive
                            ? AppColors.amberLight
                            : AppColors.slate500)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    itemType.iconData,
                    color: itemType.isActive
                        ? AppColors.amberLight
                        : AppColors.slate400,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            itemType.nameArabic,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkSurface
                                  : AppColors.lightCard,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              itemType.code,
                              style: const TextStyle(
                                fontSize: 11,
                                fontFamily: 'monospace',
                                color: AppColors.slate400,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: (itemType.isActive
                                      ? AppColors.success
                                      : AppColors.slate500)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              itemType.isActive ? 'ظاهر للورش' : 'مخفي',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: itemType.isActive
                                    ? AppColors.success
                                    : AppColors.slate400,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'الأنظمة المسموحة: ${itemType.supportsAllProfileSystems ? "كل الأنظمة (*)" : itemType.allowedProfileSystemIds.join("، ")}  •  الترتيب: ${itemType.sortOrder}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: isDark ? AppColors.slate400 : AppColors.slate600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Rules summary chips + warning if custom type has no rules yet
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _StatChip(
                  icon: Icons.content_cut_rounded,
                  label: 'قواعد القص والزجاج: $cuttingCount',
                  color: AppColors.glassBlueLight,
                ),
                _StatChip(
                  icon: Icons.extension_outlined,
                  label: accessoryCount > 0
                      ? 'قواعد الإكسسوارات: $accessoryCount'
                      : (itemType.code == 'window' || itemType.code == 'facade'
                            ? 'إكسسوارات قياسية مدمجة'
                            : 'قواعد الإكسسوارات: 0'),
                  color: AppColors.amberLight,
                ),
                if (isCustomWithoutRules)
                  const _StatChip(
                    icon: Icons.warning_amber_rounded,
                    label: 'لا توجد قواعد مخصصة لهذا النوع بعد',
                    color: AppColors.error,
                  ),
              ],
            ),

            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: (isDark ? AppColors.darkBorder : AppColors.lightBorder)
                  .withValues(alpha: 0.65),
            ),
            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                TextButton.icon(
                  icon: Icon(
                    itemType.isActive
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 16,
                  ),
                  label: Text(itemType.isActive ? 'إخفاء' : 'إظهار'),
                  onPressed: onToggleVisibility,
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('تعديل النوع'),
                  onPressed: onEdit,
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.rule_folder_rounded, size: 16),
                  label: const Text('قواعد القص والإكسسوارات'),
                  onPressed: onManageRules,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.32)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
