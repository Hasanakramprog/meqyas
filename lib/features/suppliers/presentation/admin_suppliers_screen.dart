import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_colors.dart';
import '../data/suppliers_repository.dart';
import '../domain/supplier.dart';
import 'widgets/map_location_picker_dialog.dart';

class AdminSuppliersScreen extends ConsumerStatefulWidget {
  const AdminSuppliersScreen({super.key});

  @override
  ConsumerState<AdminSuppliersScreen> createState() =>
      _AdminSuppliersScreenState();
}

class _AdminSuppliersScreenState extends ConsumerState<AdminSuppliersScreen> {
  String _statusFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final suppliersAsync = ref.watch(suppliersListProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الموردين'),
      ),
      body: suppliersAsync.when(
        data: (suppliers) {
          final pendingCount = suppliers.where((s) => s.isPending).length;
          final activeCount = suppliers.where((s) => s.isActive).length;
          final suspendedCount = suppliers.where((s) => s.isSuspended).length;

          final filtered = suppliers.where((s) {
            if (_statusFilter == 'all') return true;
            return s.status.name == _statusFilter;
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  Text(
                    'الموردون المسجلون (${suppliers.length})',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                    label: const Text('إنشاء حساب مورد جديد'),
                    onPressed: () =>
                        _showCreateSupplierAccountDialog(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Status Filter Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip('الكل (${suppliers.length})', 'all'),
                    const SizedBox(width: 8),
                    _filterChip(
                      'بانتظار الموافقة ($pendingCount)',
                      SupplierStatus.pending.name,
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      'معتمدون ($activeCount)',
                      SupplierStatus.active.name,
                    ),
                    const SizedBox(width: 8),
                    _filterChip(
                      'موقوفون ($suspendedCount)',
                      SupplierStatus.suspended.name,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (filtered.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text('لا يوجد موردون في هذا التصنيف حالياً'),
                  ),
                )
              else
                ...filtered.map(
                  (supplier) => _buildSupplierCard(context, theme, supplier),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ في تحميل الموردين: $e')),
      ),
    );
  }

  Widget _filterChip(String label, String key) {
    final selected = _statusFilter == key;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: AppColors.amberPrimary.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        color: selected ? AppColors.amberPrimary : null,
      ),
      onSelected: (v) {
        if (v) setState(() => _statusFilter = key);
      },
    );
  }

  Widget _buildSupplierCard(
    BuildContext context,
    ThemeData theme,
    Supplier supplier,
  ) {
    final statusColor = supplier.isPending
        ? AppColors.amberPrimary
        : (supplier.isActive ? AppColors.success : AppColors.error);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: supplier.isPending
              ? AppColors.amberPrimary.withValues(alpha: 0.5)
              : Colors.transparent,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.local_shipping_rounded,
                    color: statusColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            supplier.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          _badge(
                            'مورد ${supplier.type.arabicLabel}',
                            AppColors.glassBlue,
                          ),
                          _badge(supplier.status.arabicLabel, statusColor),
                        ],
                      ),
                      if (supplier.displayRegion.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'المنطقة: ${supplier.displayRegion}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.slate400,
                          ),
                        ),
                      ],
                      if (supplier.email.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          supplier.email,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.slate400,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // WhatsApp numbers & GPS map button
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final wa in supplier.allWhatsappNumbers)
                  Chip(
                    avatar: const Icon(
                      Icons.chat_rounded,
                      size: 16,
                      color: AppColors.success,
                    ),
                    label: Text('واتساب: $wa'),
                  ),
                if (supplier.hasGpsLocation)
                  ActionChip(
                    avatar: const Icon(
                      Icons.location_on_rounded,
                      size: 16,
                      color: AppColors.error,
                    ),
                    label: Text(
                      'الموقع GPS (${supplier.latitude!.toStringAsFixed(3)}, ${supplier.longitude!.toStringAsFixed(3)})',
                    ),
                    onPressed: () {
                      final uri = supplier.googleMapsUri;
                      if (uri != null) {
                        launchUrl(uri, mode: LaunchMode.externalApplication);
                      }
                    },
                  ),
              ],
            ),
            const Divider(height: 20),

            // Admin Actions (Spec §6: Approve, Edit, Change Type, Suspend, Delete)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (supplier.isPending)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.check_circle_outline, size: 17),
                    label: const Text('موافقة وتفعيل الحساب'),
                    onPressed: () async {
                      await ref
                          .read(suppliersRepositoryProvider)
                          .approveSupplier(supplier);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('تمت الموافقة على ${supplier.name}'),
                          ),
                        );
                      }
                    },
                  ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('تعديل البيانات'),
                  onPressed: () =>
                      _showEditSupplierDialog(context, ref, supplier),
                ),
                PopupMenuButton<SupplierType>(
                  tooltip: 'تغيير نوع المورد',
                  onSelected: (newType) async {
                    if (newType == supplier.type) return;
                    await ref
                        .read(suppliersRepositoryProvider)
                        .changeSupplierType(supplier, newType);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'تم تغيير نوع ${supplier.name} إلى مورد ${newType.arabicLabel}',
                          ),
                        ),
                      );
                    }
                  },
                  itemBuilder: (_) => SupplierType.values
                      .map(
                        (t) => PopupMenuItem(
                          value: t,
                          child: Row(
                            children: [
                              if (t == supplier.type)
                                const Icon(
                                  Icons.check,
                                  size: 16,
                                  color: AppColors.amberPrimary,
                                )
                              else
                                const SizedBox(width: 16),
                              const SizedBox(width: 8),
                              Text('مورد ${t.arabicLabel}'),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: AppColors.slate400),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.swap_horiz_rounded, size: 16),
                        SizedBox(width: 6),
                        Text('تغيير النوع', style: TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                ),
                if (supplier.isActive)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.amberPrimary,
                    ),
                    icon: const Icon(Icons.pause_circle_outline, size: 16),
                    label: const Text('إيقاف مؤقت'),
                    onPressed: () async {
                      await ref
                          .read(suppliersRepositoryProvider)
                          .suspendSupplier(supplier);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content:
                                Text('تم إيقاف ${supplier.name} مؤقتاً'),
                          ),
                        );
                      }
                    },
                  )
                else if (supplier.isSuspended)
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.play_circle_outline, size: 16),
                    label: const Text('إعادة التفعيل'),
                    onPressed: () async {
                      await ref
                          .read(suppliersRepositoryProvider)
                          .reactivateSupplier(supplier);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('تم إعادة تفعيل ${supplier.name}'),
                          ),
                        );
                      }
                    },
                  ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('حذف'),
                  onPressed: () => _confirmDeleteSupplier(context, supplier),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Future<void> _confirmDeleteSupplier(
    BuildContext context,
    Supplier supplier,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تأكيد حذف المورد'),
        content: Text(
          'هل أنت متأكد من حذف "${supplier.name}" نهائياً؟ سيتم حذف سجل المورد، وحسابه من جدول المستخدمين، وجميع الطلبيات المرتبطة به.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('حذف نهائياً'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(suppliersRepositoryProvider).deleteSupplier(supplier);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تم حذف ${supplier.name}')),
        );
      }
    }
  }

  Future<void> _showCreateSupplierAccountDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    final whatsappCtrls = <TextEditingController>[TextEditingController()];
    final regionCtrl = TextEditingController();
    var selectedType = SupplierType.comprehensive;
    double? lat;
    double? lng;
    var isSaving = false;
    String? errorMsg;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('إنشاء مورد جديد مع حساب دخول'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم الشركة / المورد *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<SupplierType>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(
                      labelText: 'نوع المورد *',
                      border: OutlineInputBorder(),
                    ),
                    items: SupplierType.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text('مورد ${t.arabicLabel}'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedType = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'البريد الإلكتروني للدخول *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passwordCtrl,
                    obscureText: true,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'كلمة المرور المبدئية *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < whatsappCtrls.length; i++) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: whatsappCtrls[i],
                            keyboardType: TextInputType.phone,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(
                              labelText: i == 0
                                  ? 'رقم واتساب رئيسي *'
                                  : 'رقم واتساب إضافي ${i + 1}',
                              hintText: '9665XXXXXXXX',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        if (whatsappCtrls.length > 1)
                          IconButton(
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              color: AppColors.error,
                            ),
                            onPressed: () {
                              setDialogState(() {
                                whatsappCtrls[i].dispose();
                                whatsappCtrls.removeAt(i);
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => setDialogState(
                        () => whatsappCtrls.add(TextEditingController()),
                      ),
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('إضافة رقم واتساب آخر'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: regionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'المنطقة / المدينة',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await MapLocationPickerDialog.show(
                        ctx,
                        initialLatitude: lat,
                        initialLongitude: lng,
                      );
                      if (picked != null) {
                        setDialogState(() {
                          lat = picked.latitude;
                          lng = picked.longitude;
                        });
                      }
                    },
                    icon: Icon(
                      lat != null ? Icons.check_circle : Icons.map_outlined,
                      color: lat != null
                          ? AppColors.success
                          : AppColors.amberPrimary,
                    ),
                    label: Text(
                      lat != null
                          ? 'الموقع: ${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)} — تعديل'
                          : 'تحديد الموقع على الخريطة (GPS)',
                    ),
                  ),
                  if (errorMsg != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      errorMsg!,
                      style:
                          const TextStyle(color: AppColors.error, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (nameCtrl.text.trim().isEmpty) {
                        setDialogState(
                          () => errorMsg = 'يرجى إدخال اسم المورد',
                        );
                        return;
                      }
                      setDialogState(() {
                        isSaving = true;
                        errorMsg = null;
                      });
                      final waList = whatsappCtrls
                          .map((c) => c.text.trim())
                          .where((s) => s.isNotEmpty)
                          .toList();
                      final primaryPhone =
                          waList.isNotEmpty ? waList.first : '';
                      try {
                        if (emailCtrl.text.trim().isNotEmpty &&
                            passwordCtrl.text.isNotEmpty) {
                          await ref
                              .read(suppliersRepositoryProvider)
                              .createSupplierAccount(
                                email: emailCtrl.text,
                                password: passwordCtrl.text,
                                name: nameCtrl.text,
                                phone: primaryPhone,
                                whatsappPhones: waList,
                                address: regionCtrl.text,
                                type: selectedType,
                                latitude: lat,
                                longitude: lng,
                              );
                        } else {
                          await ref
                              .read(suppliersRepositoryProvider)
                              .saveSupplier(
                                Supplier(
                                  id: '',
                                  name: nameCtrl.text,
                                  phone: primaryPhone,
                                  whatsappPhones: waList,
                                  address: regionCtrl.text,
                                  region: regionCtrl.text,
                                  latitude: lat,
                                  longitude: lng,
                                  type: selectedType,
                                  status: SupplierStatus.active,
                                ),
                              );
                        }
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('تم تسجيل المورد بنجاح'),
                            ),
                          );
                        }
                      } catch (e) {
                        setDialogState(() {
                          isSaving = false;
                          errorMsg = 'تعذر إنشاء الحساب: $e';
                        });
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('إنشاء وحفظ'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditSupplierDialog(
    BuildContext context,
    WidgetRef ref,
    Supplier supplier,
  ) async {
    final nameCtrl = TextEditingController(text: supplier.name);
    final regionCtrl = TextEditingController(text: supplier.displayRegion);
    final initialWa = supplier.allWhatsappNumbers;
    final whatsappCtrls = initialWa.isNotEmpty
        ? initialWa.map((p) => TextEditingController(text: p)).toList()
        : [TextEditingController()];
    var selectedType = supplier.type;
    var lat = supplier.latitude;
    var lng = supplier.longitude;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('تعديل بيانات المورد'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم الشركة / المورد',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<SupplierType>(
                    initialValue: selectedType,
                    decoration: const InputDecoration(
                      labelText: 'نوع المورد',
                      border: OutlineInputBorder(),
                    ),
                    items: SupplierType.values
                        .map(
                          (t) => DropdownMenuItem(
                            value: t,
                            child: Text('مورد ${t.arabicLabel}'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedType = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < whatsappCtrls.length; i++) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: whatsappCtrls[i],
                            keyboardType: TextInputType.phone,
                            textDirection: TextDirection.ltr,
                            decoration: InputDecoration(
                              labelText: i == 0
                                  ? 'رقم واتساب رئيسي'
                                  : 'رقم واتساب ${i + 1}',
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        if (whatsappCtrls.length > 1)
                          IconButton(
                            icon: const Icon(
                              Icons.remove_circle_outline,
                              color: AppColors.error,
                            ),
                            onPressed: () {
                              setDialogState(() {
                                whatsappCtrls[i].dispose();
                                whatsappCtrls.removeAt(i);
                              });
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => setDialogState(
                        () => whatsappCtrls.add(TextEditingController()),
                      ),
                      icon: const Icon(Icons.add_circle_outline, size: 18),
                      label: const Text('إضافة رقم واتساب آخر'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: regionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'المنطقة / المدينة',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await MapLocationPickerDialog.show(
                        ctx,
                        initialLatitude: lat,
                        initialLongitude: lng,
                      );
                      if (picked != null) {
                        setDialogState(() {
                          lat = picked.latitude;
                          lng = picked.longitude;
                        });
                      }
                    },
                    icon: Icon(
                      lat != null ? Icons.check_circle : Icons.map_outlined,
                      color: lat != null
                          ? AppColors.success
                          : AppColors.amberPrimary,
                    ),
                    label: Text(
                      lat != null
                          ? 'الموقع GPS: ${lat!.toStringAsFixed(4)}, ${lng!.toStringAsFixed(4)} — تعديل'
                          : 'تحديد الموقع على الخريطة (GPS)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () async {
                final waList = whatsappCtrls
                    .map((c) => c.text.trim())
                    .where((s) => s.isNotEmpty)
                    .toList();
                await ref.read(suppliersRepositoryProvider).saveSupplier(
                      supplier.copyWith(
                        name: nameCtrl.text,
                        phone: waList.isNotEmpty ? waList.first : '',
                        whatsappPhones: waList,
                        address: regionCtrl.text,
                        region: regionCtrl.text,
                        latitude: lat,
                        longitude: lng,
                        type: selectedType,
                      ),
                    );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('حفظ التعديلات'),
            ),
          ],
        ),
      ),
    );
  }
}
