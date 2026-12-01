import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_colors.dart';
import '../data/suppliers_repository.dart';
import '../domain/supplier.dart';

class SuppliersDirectoryScreen extends ConsumerStatefulWidget {
  const SuppliersDirectoryScreen({super.key});

  @override
  ConsumerState<SuppliersDirectoryScreen> createState() =>
      _SuppliersDirectoryScreenState();
}

class _SuppliersDirectoryScreenState
    extends ConsumerState<SuppliersDirectoryScreen> {
  String _selectedType = 'all';

  @override
  Widget build(BuildContext context) {
    final suppliersAsync = ref.watch(activeSuppliersListProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('دليل الموردين المعتمدين'),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (context.mounted) context.go('/auth/login');
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: suppliersAsync.when(
        data: (suppliers) {
          final filtered = suppliers.where((s) {
            if (_selectedType == 'all') return true;
            return s.type.name == _selectedType;
          }).toList();

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Filter by Supplier Type
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _typeChip('الكل (${suppliers.length})', 'all'),
                    const SizedBox(width: 8),
                    for (final t in SupplierType.values) ...[
                      _typeChip(
                        '${t.arabicLabel} (${suppliers.where((s) => s.type == t).length})',
                        t.name,
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (filtered.isEmpty)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Text('لا يوجد موردون معتمدون في هذا التصنيف حالياً'),
                  ),
                )
              else
                ...filtered.map((supplier) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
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
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppColors.amberPrimary
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.storefront_rounded,
                                  color: AppColors.amberLight,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          supplier.name,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 9,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.glassBlue
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                          ),
                                          child: Text(
                                            'مورد ${supplier.type.arabicLabel}',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.glassBlue,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (supplier.displayRegion.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.place_outlined,
                                            size: 14,
                                            color: AppColors.slate400,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              supplier.displayRegion,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                color: AppColors.slate400,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final wa in supplier.allWhatsappNumbers)
                                OutlinedButton.icon(
                                  icon: const Icon(
                                    Icons.chat_rounded,
                                    size: 16,
                                    color: AppColors.success,
                                  ),
                                  label: Text('تواصل واتساب ($wa)'),
                                  onPressed: () =>
                                      _openWhatsApp(wa, supplier.name),
                                ),
                              if (supplier.hasGpsLocation)
                                OutlinedButton.icon(
                                  icon: const Icon(
                                    Icons.location_on_rounded,
                                    size: 16,
                                    color: AppColors.error,
                                  ),
                                  label: const Text('الموقع على الخريطة'),
                                  onPressed: () {
                                    final uri = supplier.googleMapsUri;
                                    if (uri != null) {
                                      launchUrl(
                                        uri,
                                        mode: LaunchMode.externalApplication,
                                      );
                                    }
                                  },
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('خطأ في تحميل الموردين: $e')),
      ),
    );
  }

  Widget _typeChip(String label, String key) {
    final isSelected = _selectedType == key;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.amberPrimary.withValues(alpha: 0.2),
      labelStyle: TextStyle(
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? AppColors.amberPrimary : null,
      ),
      onSelected: (selected) {
        if (selected) setState(() => _selectedType = key);
      },
    );
  }

  Future<void> _openWhatsApp(String phone, String supplierName) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final msg = Uri.encodeComponent(
      'السلام عليكم $supplierName، أتواصل معكم عبر تطبيق مقياس للاستفسار عن توريد المواد.',
    );
    final url = Uri.parse('https://wa.me/$cleanPhone?text=$msg');
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }
}
