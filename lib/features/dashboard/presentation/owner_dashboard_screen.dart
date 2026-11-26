import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/motion/animated_dialog.dart';
import '../../../core/widgets/motion/shimmer_skeleton.dart';
import '../../../core/widgets/motion/staggered_entrance.dart';
import '../../../core/widgets/offline_sync_banner.dart';
import '../../auth/presentation/controllers/auth_controller.dart';
import '../../cut_optimization/data/cut_plan_repository.dart';
import '../../cut_optimization/presentation/screens/remnants_screen.dart';
import '../../orders/data/orders_repository.dart';
import '../../orders/domain/order_model.dart';
import '../../projects/data/projects_repository.dart';
import '../../projects/domain/models/project.dart';
import '../../rules/data/rules_repository.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/dashboard_workflow_guide.dart';
import 'widgets/dashboard_workspace_tabs.dart';
import 'widgets/project_overview_card.dart';
import 'widgets/supply_hub_tab.dart';
import 'widgets/workshop_tools_tab.dart';

class OwnerDashboardScreen extends ConsumerStatefulWidget {
  const OwnerDashboardScreen({super.key});

  @override
  ConsumerState<OwnerDashboardScreen> createState() =>
      _OwnerDashboardScreenState();
}

class _OwnerDashboardScreenState extends ConsumerState<OwnerDashboardScreen> {
  int _selectedTabIndex = 0; // 0: المشاريع, 1: التوريد, 2: الأدوات, 3: الفضلات
  String _searchQuery = '';
  bool? _guideExpandedOverride;
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (_selectedTabIndex != index) {
      setState(() => _selectedTabIndex = index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobileLayout = screenWidth < 700;

    final currentUser = ref.watch(currentUserProvider).value;
    final ownerUid = currentUser?.uid ?? '';

    final workshops = ref.watch(ownerWorkshopsProvider(ownerUid)).value ?? [];
    final activeWorkshopId =
        ref.watch(activeWorkshopIdProvider) ??
        (workshops.isNotEmpty
            ? workshops.first.id
            : (currentUser?.workshopId ?? ''));

    final activeWorkshop = workshops.firstWhere(
      (w) => w.id == activeWorkshopId,
      orElse: () => WorkshopInfo(
        id: activeWorkshopId,
        name: workshops.isNotEmpty ? workshops.first.name : 'ورشة العمل',
        location: workshops.isNotEmpty ? workshops.first.location : '',
        phone: workshops.isNotEmpty ? workshops.first.phone : '',
      ),
    );

    final projectsAsync = ref.watch(workshopProjectsProvider(activeWorkshopId));
    final ordersAsync = ref.watch(workshopOrdersProvider(activeWorkshopId));
    final remnantsAsync = ref.watch(remnantsProvider(activeWorkshopId));
    final projectsList = projectsAsync.value ?? [];
    final ordersList = ordersAsync.value ?? [];
    final availableRemnantsCount = (remnantsAsync.value ?? const [])
        .where((r) => r.isAvailable)
        .length;

    final totalUnits = projectsList.fold<int>(0, (sum, p) => sum + p.unitCount);
    final activeClients = projectsList
        .map((p) => p.clientName)
        .where((n) => n.isNotEmpty)
        .toSet()
        .length;
    final quotedOrdersCount = ordersList
        .where((o) => o.status == OrderStatus.quoted)
        .length;

    // Auto-expand workflow guide when a workshop has no projects yet;
    // once projects exist, collapse by default unless toggled open by the user.
    final isGuideExpanded =
        _guideExpandedOverride ??
        (!projectsAsync.isLoading && projectsList.isEmpty);

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      appBar: DashboardHeader(
        activeWorkshop: activeWorkshop,
        activeWorkshopId: activeWorkshopId,
        workshops: workshops,
        projectsCount: projectsList.length,
        totalUnits: totalUnits,
        activeClients: activeClients,
        ownerName: currentUser?.fullName ?? '',
        onWorkshopChanged: (newId) => ref
            .read(activeWorkshopIdProvider.notifier)
            .setWorkshopId(newId),
        onAddWorkshop: () => _showNewWorkshopDialog(context),
        onOpenScanner: () => context.push('/scanner'),
        onOpenRules: () => context.push(
          '/dashboard/owner/rules?workshopId=$activeWorkshopId',
        ),
        onSignOut: () => OfflineLogoutGuard.confirmAndSignOut(context),
        onKpiProjectsTap: () => _selectTab(0),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Workspace Navigation Bar (Tabs on Tablet/Desktop, Action Header on Mobile)
          DashboardWorkspaceBar(
            selectedIndex: _selectedTabIndex,
            isMobileLayout: isMobileLayout,
            projectsCount: projectsList.length,
            ordersCount: ordersList.length,
            quotedOrdersCount: quotedOrdersCount,
            availableRemnantsCount: availableRemnantsCount,
            isGuideExpanded: isGuideExpanded,
            onTabSelected: _selectTab,
            onCreateProject: () =>
                _showNewProjectDialog(context, activeWorkshopId),
            onToggleGuide: () =>
                setState(() => _guideExpandedOverride = !isGuideExpanded),
          ),

          // Main Workspace Viewport with Smooth Fade + Slide Transitions
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_selectedTabIndex == 0 && isGuideExpanded)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                        child: DashboardWorkflowGuide(
                          isExpanded: isGuideExpanded,
                          hasProjects: projectsList.isNotEmpty,
                          onToggle: () => setState(
                            () => _guideExpandedOverride = !isGuideExpanded,
                          ),
                          onCreateProject: () =>
                              _showNewProjectDialog(context, activeWorkshopId),
                          onGoToProjects: () => _selectTab(0),
                          onGoToSupply: () => _selectTab(1),
                          onGoToRemnants: () => _selectTab(3),
                        ),
                      ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) {
                          final slide = Tween<Offset>(
                            begin: const Offset(0, 0.02),
                            end: Offset.zero,
                          ).animate(animation);
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: slide,
                              child: child,
                            ),
                          );
                        },
                        child: KeyedSubtree(
                          key: ValueKey('owner_tab_$_selectedTabIndex'),
                          child: _buildActiveTabBody(
                            context: context,
                            isDark: isDark,
                            activeWorkshopId: activeWorkshopId,
                            workshopsCount: workshops.length,
                            projectsAsync: projectsAsync,
                            ordersList: ordersList,
                            availableRemnantsCount: availableRemnantsCount,
                            totalUnits: totalUnits,
                            activeClients: activeClients,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Slim Technical Status Footer Bar (tablet/desktop only to maximize mobile space)
          if (!isMobileLayout)
            _buildCompactStatusBar(
              activeWorkshop: activeWorkshop,
              workshopsCount: workshops.length,
              isDark: isDark,
            ),
        ],
      ),
      bottomNavigationBar: isMobileLayout
          ? DashboardMobileBottomNav(
              selectedIndex: _selectedTabIndex,
              quotedOrdersCount: quotedOrdersCount,
              availableRemnantsCount: availableRemnantsCount,
              onTabSelected: _selectTab,
            )
          : null,
    );
  }

  Widget _buildActiveTabBody({
    required BuildContext context,
    required bool isDark,
    required String activeWorkshopId,
    required int workshopsCount,
    required AsyncValue<List<Project>> projectsAsync,
    required List<OrderModel> ordersList,
    required int availableRemnantsCount,
    required int totalUnits,
    required int activeClients,
  }) {
    switch (_selectedTabIndex) {
      case 0:
        return _buildProjectsTabWorkspace(
          context: context,
          projectsAsync: projectsAsync,
          activeWorkshopId: activeWorkshopId,
          isDark: isDark,
          totalUnits: totalUnits,
          activeClients: activeClients,
        );
      case 1:
        return SupplyHubTab(
          orders: ordersList,
          onOpenOrders: () => context.push(
            '/dashboard/owner/orders?workshopId=$activeWorkshopId',
          ),
          onOpenSuppliers: () => context.push('/dashboard/owner/suppliers'),
          onOpenOrderDetail: (order) => context.push(
            '/dashboard/owner/orders/${order.id}?workshopId=$activeWorkshopId',
          ),
          onGoToProjects: () => _selectTab(0),
        );
      case 2:
        return WorkshopToolsTab(
          availableRemnantsCount: availableRemnantsCount,
          workshopsCount: workshopsCount,
          onOpenRules: () => context.push(
            '/dashboard/owner/rules?workshopId=$activeWorkshopId',
          ),
          onOpenRemnants: () => _selectTab(3),
          onOpenScanner: () => context.push('/scanner'),
          onAddWorkshop: () => _showNewWorkshopDialog(context),
        );
      case 3:
      default:
        return RemnantsScreen(
          workshopId: activeWorkshopId,
          embedded: true,
        );
    }
  }

  /// TAB 0: Projects & Measurements Workspace
  Widget _buildProjectsTabWorkspace({
    required BuildContext context,
    required AsyncValue<List<Project>> projectsAsync,
    required String activeWorkshopId,
    required bool isDark,
    required int totalUnits,
    required int activeClients,
  }) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final showMobileKpiStrip = screenWidth < 880;
    final projectsCount = projectsAsync.value?.length ?? 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Animated KPI Strip on mobile/tablet
          if (showMobileKpiStrip) ...[
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  DashboardKpiPill(
                    icon: Icons.folder_copy_outlined,
                    label: 'المشاريع',
                    value: projectsCount,
                    color: AppColors.amberLight,
                  ),
                  const SizedBox(width: 8),
                  DashboardKpiPill(
                    icon: Icons.window_rounded,
                    label: 'وحدات القياس',
                    value: totalUnits,
                    color: AppColors.glassBlueLight,
                  ),
                  const SizedBox(width: 8),
                  DashboardKpiPill(
                    icon: Icons.people_alt_outlined,
                    label: 'العملاء',
                    value: activeClients,
                    color: AppColors.success,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Search Bar with Working Clear Button Controller
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText:
                  'ابحث باسم المشروع أو العميل أو الهاتف أو الموقع...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.glassBlueLight,
                size: 20,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'مسح البحث',
                      icon: const Icon(Icons.clear_rounded, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppColors.glassBlueLight,
                  width: 1.4,
                ),
              ),
            ),
            onChanged: (val) =>
                setState(() => _searchQuery = val.trim().toLowerCase()),
          ),
          const SizedBox(height: 12),

          // Projects Grid / Skeleton Loading / Empty State
          Expanded(
            child: projectsAsync.when(
              data: (projects) {
                final filtered = projects.where((p) {
                  if (_searchQuery.isEmpty) return true;
                  return p.name.toLowerCase().contains(_searchQuery) ||
                      p.clientName.toLowerCase().contains(_searchQuery) ||
                      p.clientPhone.toLowerCase().contains(_searchQuery) ||
                      p.location.toLowerCase().contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return _buildEmptyProjectsState(
                    context,
                    activeWorkshopId,
                    isDark,
                  );
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 1060
                        ? 3
                        : (constraints.maxWidth >= 660 ? 2 : 1);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_searchQuery.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'نتائج البحث: ${filtered.length} من ${projects.length} مشروع',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.slate400
                                    : AppColors.slate600,
                              ),
                            ),
                          ),
                        ],
                        Expanded(
                          child: GridView.builder(
                            padding: const EdgeInsets.only(bottom: 16),
                            itemCount: filtered.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent: 152,
                                ),
                            itemBuilder: (context, index) {
                              final project = filtered[index];
                              return ProjectOverviewCard(
                                key: ValueKey(project.id),
                                project: project,
                                index: index,
                                onOpenMeasurements: () => context.push(
                                  '/dashboard/owner/projects/${project.id}?workshopId=$activeWorkshopId',
                                ),
                                onOpenRequirements: () => context.push(
                                  '/dashboard/owner/projects/${project.id}/requirements?workshopId=$activeWorkshopId',
                                ),
                                onDelete: () => _confirmDeleteProject(
                                  context,
                                  activeWorkshopId,
                                  project,
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
              loading: () => const ProjectCardSkeletonGrid(),
              error: (err, _) => Center(
                child: Text(
                  'حدث خطأ أثناء تحميل المشاريع: $err',
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyProjectsState(
    BuildContext context,
    String activeWorkshopId,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    final isSearching = _searchQuery.isNotEmpty;

    return Center(
      child: StaggeredEntrance(
        index: 0,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 460),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: (isSearching
                          ? AppColors.glassBlue
                          : AppColors.amberPrimary)
                      .withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSearching
                      ? Icons.search_off_rounded
                      : Icons.folder_open_rounded,
                  size: 40,
                  color: isSearching
                      ? AppColors.glassBlueLight
                      : AppColors.amberLight,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isSearching
                    ? 'لا توجد مشاريع مطابقة لبحثك'
                    : 'لا توجد مشاريع مسجلة لهذه الورشة بعد',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isSearching
                    ? 'جرب البحث باسم آخر أو امسح نص البحث لعرض جميع المشاريع.'
                    : 'ابدأ بإضافة أول مشروع لحفظ قياسات الشبابيك وحساب الاحتياجات وخطط التقطيع تلقائياً.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.slate400,
                ),
              ),
              const SizedBox(height: 18),
              if (isSearching)
                OutlinedButton.icon(
                  icon: const Icon(Icons.clear_rounded, size: 17),
                  label: const Text('مسح البحث'),
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  },
                )
              else
                ElevatedButton.icon(
                  icon: const Icon(Icons.add_business_rounded),
                  label: const Text('إنشاء أول مشروع الآن'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.amberLight,
                    foregroundColor: AppColors.darkBackground,
                  ),
                  onPressed: () =>
                      _showNewProjectDialog(context, activeWorkshopId),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Slim Technical Status Footer Bar (tablet/desktop)
  Widget _buildCompactStatusBar({
    required WorkshopInfo activeWorkshop,
    required int workshopsCount,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          ),
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 4,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.precision_manufacturing_outlined,
                size: 13,
                color: AppColors.amberLight,
              ),
              const SizedBox(width: 6),
              Text(
                'الورشة: ${activeWorkshop.name}${activeWorkshop.location.isNotEmpty ? " (${activeWorkshop.location})" : ""}',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'طول القضيب القياسي: 660 سم  •  الفروع المرتبطة: $workshopsCount',
                style: TextStyle(
                  fontSize: 11,
                  fontFamily: 'monospace',
                  color: isDark ? AppColors.slate400 : AppColors.slate600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteProject(
    BuildContext context,
    String workshopId,
    Project project,
  ) async {
    final confirmed = await showAnimatedAppDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.error.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.delete_forever_rounded,
                color: AppColors.error,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'حذف المشروع نهائياً',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Text(
          'هل أنت متأكد من حذف مشروع «${project.name}»؟\n\n'
          'سيتم حذف جميع البيانات المرتبطة به في قاعدة البيانات:\n'
          '• وحدات القياس والشبابيك\n'
          '• جدول احتياجات المشروع من المواد\n'
          '• خطط القص والملفات والفضلات المرتبطة به\n'
          '• بنود السلة والمسودات المرتبطة بالمشروع',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'حذف نهائي',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref
            .read(projectsRepositoryProvider)
            .deleteProject(workshopId, project.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم حذف مشروع «${project.name}» وجميع بياناته المرتبطة بنجاح ✅',
              ),
              backgroundColor: AppColors.success,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطأ أثناء حذف المشروع: $e')),
          );
        }
      }
    }
  }

  void _showNewProjectDialog(BuildContext context, String workshopId) {
    final nameCtrl = TextEditingController();
    final clientNameCtrl = TextEditingController();
    final clientPhoneCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    bool isSaving = false;

    showAnimatedAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.amberLight.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_business_rounded,
                    color: AppColors.amberLight,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                const Text(
                  'مشروع جديد',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم المشروع *',
                      hintText: 'مثال: فيلا النرجس، عمارة الياسمين',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: clientNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم العميل',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: clientPhoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم هاتف العميل',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationCtrl,
                    decoration: const InputDecoration(
                      labelText: 'الموقع / العنوان',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => ctx.pop(),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('يرجى إدخال اسم المشروع'),
                            ),
                          );
                          return;
                        }

                        setDialogState(() => isSaving = true);
                        try {
                          final repo = ref.read(projectsRepositoryProvider);
                          final newProj = Project(
                            id: '',
                            workshopId: workshopId,
                            name: name,
                            clientName: clientNameCtrl.text.trim(),
                            clientPhone: clientPhoneCtrl.text.trim(),
                            location: locationCtrl.text.trim(),
                            createdAt: DateTime.now(),
                            updatedAt: DateTime.now(),
                          );
                          final id = await repo.createProject(newProj);
                          if (context.mounted) {
                            ctx.pop();
                            context.push(
                              '/dashboard/owner/projects/$id?workshopId=$workshopId',
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('فشل حفظ المشروع: $e')),
                            );
                          }
                        } finally {
                          if (context.mounted) {
                            setDialogState(() => isSaving = false);
                          }
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('حفظ وفتح المشروع'),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        nameCtrl.dispose();
        clientNameCtrl.dispose();
        clientPhoneCtrl.dispose();
        locationCtrl.dispose();
      });
    });
  }

  void _showNewWorkshopDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    bool isSaving = false;

    showAnimatedAppDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.amberLight.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_home_work_rounded,
                    color: AppColors.amberLight,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'إضافة ورشة عمل جديدة',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'قم بإدخال بيانات الورشة الجديدة، وسيتم إضافتها إلى حسابك وإمكانية إدارتها فوراً.',
                    style: TextStyle(fontSize: 13, color: AppColors.slate400),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'اسم الورشة *',
                      hintText: 'مثال: ورشة الأمل، فرع العليا',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.storefront_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationCtrl,
                    decoration: const InputDecoration(
                      labelText: 'الموقع / المدينة',
                      hintText: 'مثال: الرياض - الصناعية الثانية',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'رقم هاتف الورشة',
                      hintText: 'مثال: 05xxxxxxxx',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isSaving ? null : () => ctx.pop(),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                onPressed: isSaving
                    ? null
                    : () async {
                        final name = nameCtrl.text.trim();
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('يرجى إدخال اسم الورشة'),
                            ),
                          );
                          return;
                        }

                        setDialogState(() => isSaving = true);
                        try {
                          final repo = ref.read(rulesRepositoryProvider);
                          final newId = await repo.createWorkshop(
                            name: name,
                            location: locationCtrl.text.trim(),
                            phone: phoneCtrl.text.trim(),
                          );

                          ref
                              .read(activeWorkshopIdProvider.notifier)
                              .setWorkshopId(newId);

                          if (context.mounted) {
                            ctx.pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('تم إنشاء ورشة "$name" بنجاح'),
                              ),
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('فشل إنشاء الورشة: $e')),
                            );
                          }
                        } finally {
                          if (context.mounted) {
                            setDialogState(() => isSaving = false);
                          }
                        }
                      },
                child: isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('إنشاء الورشة'),
              ),
            ],
          );
        },
      ),
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 300), () {
        nameCtrl.dispose();
        locationCtrl.dispose();
        phoneCtrl.dispose();
      });
    });
  }
}
