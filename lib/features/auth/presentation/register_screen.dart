import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../suppliers/domain/supplier.dart';
import '../../suppliers/presentation/widgets/map_location_picker_dialog.dart';
import '../domain/auth_repository.dart';
import 'controllers/auth_controller.dart';

enum _RegisterAccountType { workshop, supplier }

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  _RegisterAccountType _accountType = _RegisterAccountType.workshop;

  // Shared fields
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  // Workshop owner fields
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _workshopNameController = TextEditingController();
  final _locationController = TextEditingController();

  // Supplier self-registration fields
  final _companyNameController = TextEditingController();
  final _regionController = TextEditingController();
  final List<TextEditingController> _whatsappControllers = [
    TextEditingController(),
  ];
  SupplierType _supplierType = SupplierType.comprehensive;
  double? _pickedLat;
  double? _pickedLng;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _workshopNameController.dispose();
    _locationController.dispose();
    _passwordController.dispose();
    _companyNameController.dispose();
    _regionController.dispose();
    for (final c in _whatsappControllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _addWhatsappField() {
    setState(() {
      _whatsappControllers.add(TextEditingController());
    });
  }

  void _removeWhatsappField(int index) {
    if (_whatsappControllers.length <= 1) return;
    setState(() {
      _whatsappControllers[index].dispose();
      _whatsappControllers.removeAt(index);
    });
  }

  Future<void> _openMapPicker() async {
    final picked = await MapLocationPickerDialog.show(
      context,
      initialLatitude: _pickedLat,
      initialLongitude: _pickedLng,
    );
    if (picked != null && mounted) {
      setState(() {
        _pickedLat = picked.latitude;
        _pickedLng = picked.longitude;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final actionState = ref.watch(authActionControllerProvider);
    final isSupplier = _accountType == _RegisterAccountType.supplier;

    return Scaffold(
      appBar: AppBar(
        title: Text(isSupplier ? 'تسجيل حساب مورد جديد' : 'تسجيل ورشة جديدة'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Account Type Selector (Workshop vs Supplier)
                      SegmentedButton<_RegisterAccountType>(
                        segments: const [
                          ButtonSegment(
                            value: _RegisterAccountType.workshop,
                            icon: Icon(Icons.storefront_outlined, size: 18),
                            label: Text('ورشة ألمنيوم'),
                          ),
                          ButtonSegment(
                            value: _RegisterAccountType.supplier,
                            icon: Icon(Icons.local_shipping_outlined, size: 18),
                            label: Text('مورد مواد'),
                          ),
                        ],
                        selected: {_accountType},
                        onSelectionChanged: (selection) {
                          setState(() => _accountType = selection.first);
                        },
                      ),
                      const SizedBox(height: 20),

                      Text(
                        isSupplier
                            ? 'بيانات تسجيل المورد'
                            : 'بيانات المعلم والورشة',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isSupplier
                            ? 'سجّل شركتك كمورد معتمد — يبقى الحساب معلّقاً حتى موافقة الأدمن، وبعدها تظهر في قائمة الموردين.'
                            : 'أنشئ حسابك لبدء إدارة القياسات والمشاريع وطلبات التوريد',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDark ? AppColors.slate400 : AppColors.slate600,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Error banner if any
                      if (actionState.errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.error,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  actionState.errorMessage!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      if (!isSupplier) ...[
                        // Workshop Owner Form
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'الاسم الكامل للمعلم',
                            prefixIcon:
                                Icon(Icons.person_outline_rounded, size: 20),
                          ),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'يرجى إدخال الاسم الكامل'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _workshopNameController,
                          decoration: const InputDecoration(
                            labelText: 'اسم الورشة',
                            hintText: 'ورشة السلام للألمنيوم والزجاج',
                            prefixIcon:
                                Icon(Icons.storefront_outlined, size: 20),
                          ),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'يرجى إدخال اسم الورشة'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _locationController,
                          decoration: const InputDecoration(
                            labelText: 'موقع الورشة / المدينة',
                            hintText: 'الرياض - المنطقة الصناعية',
                            prefixIcon:
                                Icon(Icons.location_on_outlined, size: 20),
                          ),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'يرجى إدخال موقع الورشة'
                              : null,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          textDirection: TextDirection.ltr,
                          decoration: const InputDecoration(
                            labelText: 'رقم الهاتف / الواتساب',
                            hintText: '+966 50 000 0000',
                            prefixIcon: Icon(Icons.phone_outlined, size: 20),
                          ),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'يرجى إدخال رقم الهاتف'
                              : null,
                        ),
                      ] else ...[
                        // Supplier Registration Form (Spec §5)
                        TextFormField(
                          controller: _companyNameController,
                          decoration: const InputDecoration(
                            labelText: 'اسم الشركة *',
                            hintText: 'شركة النور للألمنيوم والزجاج',
                            prefixIcon: Icon(Icons.business_rounded, size: 20),
                          ),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'يرجى إدخال اسم الشركة'
                              : null,
                        ),
                        const SizedBox(height: 16),

                        // Supplier Type (شامل / ألمنيوم / زجاج)
                        Text(
                          'نوع المورد *',
                          style: theme.textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...SupplierType.values.map((t) {
                          final selected = _supplierType == t;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(() => _supplierType = t),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.amberPrimary
                                          .withValues(alpha: 0.12)
                                      : null,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.amberPrimary
                                        : (isDark
                                            ? AppColors.darkBorder
                                            : AppColors.lightBorder),
                                    width: selected ? 1.6 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      selected
                                          ? Icons.radio_button_checked
                                          : Icons.radio_button_unchecked,
                                      color: selected
                                          ? AppColors.amberPrimary
                                          : AppColors.slate400,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'مورد ${t.arabicLabel}',
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                          Text(
                                            t.arabicDescription,
                                            style: TextStyle(
                                              fontSize: 11.5,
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
                            ),
                          );
                        }),
                        const SizedBox(height: 12),

                        // Multiple WhatsApp Numbers
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'أرقام الواتساب (تصل الطلبية لكل الأرقام معاً) *',
                              style: theme.textTheme.labelLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (var i = 0; i < _whatsappControllers.length; i++) ...[
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _whatsappControllers[i],
                                  keyboardType: TextInputType.phone,
                                  textDirection: TextDirection.ltr,
                                  decoration: InputDecoration(
                                    labelText: i == 0
                                        ? 'رقم الواتساب الرئيسي *'
                                        : 'رقم واتساب إضافي ${i + 1}',
                                    hintText: '9665XXXXXXXX',
                                    prefixIcon: const Icon(
                                      Icons.chat_rounded,
                                      size: 19,
                                      color: AppColors.success,
                                    ),
                                  ),
                                  validator: (value) {
                                    if (i == 0 &&
                                        (value == null || value.trim().isEmpty)) {
                                      return 'يرجى إدخال رقم واتساب واحد على الأقل';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                              if (_whatsappControllers.length > 1)
                                IconButton(
                                  tooltip: 'حذف الرقم',
                                  icon: const Icon(
                                    Icons.remove_circle_outline,
                                    color: AppColors.error,
                                  ),
                                  onPressed: () => _removeWhatsappField(i),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                        ],
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _addWhatsappField,
                            icon: const Icon(Icons.add_circle_outline, size: 18),
                            label: const Text('إضافة رقم واتساب آخر'),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Region text + GPS Map Pin
                        TextFormField(
                          controller: _regionController,
                          decoration: const InputDecoration(
                            labelText: 'المنطقة / المدينة *',
                            hintText: 'الرياض — المنطقة الصناعية الثانية',
                            prefixIcon:
                                Icon(Icons.location_city_rounded, size: 20),
                          ),
                          validator: (value) => value == null || value.trim().isEmpty
                              ? 'يرجى كتابة اسم المنطقة'
                              : null,
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _openMapPicker,
                          icon: Icon(
                            _pickedLat != null
                                ? Icons.check_circle_rounded
                                : Icons.map_outlined,
                            color: _pickedLat != null
                                ? AppColors.success
                                : AppColors.amberPrimary,
                          ),
                          label: Text(
                            _pickedLat != null
                                ? 'تم تحديد الموقع على الخريطة (${_pickedLat!.toStringAsFixed(4)}, ${_pickedLng!.toStringAsFixed(4)}) — تعديل'
                                : 'تحديد الموقع على الخريطة (GPS)',
                          ),
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Email
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textDirection: TextDirection.ltr,
                        decoration: const InputDecoration(
                          labelText: 'البريد الإلكتروني *',
                          prefixIcon: Icon(Icons.email_outlined, size: 20),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'يرجى إدخال البريد الإلكتروني';
                          }
                          if (!value.contains('@')) {
                            return 'يرجى إدخال بريد إلكتروني صحيح';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Password
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textDirection: TextDirection.ltr,
                        decoration: InputDecoration(
                          labelText: 'كلمة المرور *',
                          prefixIcon:
                              const Icon(Icons.lock_outline_rounded, size: 20),
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                            ),
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                          ),
                        ),
                        validator: (value) => value == null || value.length < 6
                            ? 'كلمة المرور يجب ألا تقل عن 6 خانات'
                            : null,
                      ),
                      const SizedBox(height: 24),

                      // Submit
                      ElevatedButton(
                        onPressed: actionState.isLoading
                            ? null
                            : () async {
                                if (!_formKey.currentState!.validate()) return;
                                if (isSupplier) {
                                  final waNumbers = _whatsappControllers
                                      .map((c) => c.text.trim())
                                      .where((s) => s.isNotEmpty)
                                      .toList();
                                  await ref
                                      .read(authActionControllerProvider.notifier)
                                      .signUpSupplier(
                                        SupplierSignUpData(
                                          companyName:
                                              _companyNameController.text,
                                          email: _emailController.text,
                                          password: _passwordController.text,
                                          whatsappPhones: waNumbers,
                                          supplierType: _supplierType,
                                          region: _regionController.text,
                                          latitude: _pickedLat,
                                          longitude: _pickedLng,
                                        ),
                                      );
                                } else {
                                  await ref
                                      .read(authActionControllerProvider.notifier)
                                      .signUp(
                                        SignUpData(
                                          fullName: _nameController.text,
                                          email: _emailController.text,
                                          password: _passwordController.text,
                                          phone: _phoneController.text,
                                          workshopName:
                                              _workshopNameController.text,
                                          workshopLocation:
                                              _locationController.text,
                                        ),
                                      );
                                }
                              },
                        child: actionState.isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                isSupplier
                                    ? 'إنشاء حساب المورد (بانتظار موافقة الأدمن)'
                                    : 'تسجيل وإنشاء الورشة',
                              ),
                      ),
                      const SizedBox(height: 16),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'لديك حساب بالفعل؟',
                            style: theme.textTheme.bodySmall,
                          ),
                          TextButton(
                            onPressed: () => context.pop(),
                            child: const Text('تسجيل الدخول'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
