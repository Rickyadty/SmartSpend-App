import 'package:go_router/go_router.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/utils/currency.dart';
import '../state/app_scope.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'neu_widgets.dart';

const double _wideBreakpoint = 720.0;

/// Top scroll clearance so screen content starts cleanly below the floating
/// [LiquidGlassAppBar] on mobile while still scrolling behind it.
double appShellTopPadding(BuildContext context) {
  final isWide = MediaQuery.sizeOf(context).width > _wideBreakpoint;
  if (isWide) return 16.0;
  return MediaQuery.paddingOf(context).top + 74.0;
}

class _NavDestination {
  const _NavDestination({
    required this.location,
    required this.label,
    required this.shortLabel,
    required this.icon,
    required this.selectedIcon,
    this.branchIndex,
  });

  final String location;
  final String label;
  final String shortLabel;
  final IconData icon;
  final IconData selectedIcon;
  final int? branchIndex;
}

const List<_NavDestination> _navDestinations = <_NavDestination>[
  _NavDestination(
    location: '/dashboard',
    label: 'Dashboard',
    shortLabel: 'Ringkas',
    icon: Icons.dashboard_outlined,
    selectedIcon: Icons.dashboard_rounded,
    branchIndex: 0,
  ),
  _NavDestination(
    location: '/transactions',
    label: 'Transaksi',
    shortLabel: 'Transaksi',
    icon: Icons.swap_horiz_rounded,
    selectedIcon: Icons.swap_horiz_rounded,
    branchIndex: 1,
  ),
  _NavDestination(
    location: '/budgets',
    label: 'Budget',
    shortLabel: 'Budget',
    icon: Icons.pie_chart_outline_rounded,
    selectedIcon: Icons.pie_chart_rounded,
    branchIndex: 2,
  ),
  _NavDestination(
    location: '/assistant',
    label: 'SmartSpend AI',
    shortLabel: 'AI',
    icon: Icons.forum_outlined,
    selectedIcon: Icons.forum_rounded,
    branchIndex: 3,
  ),
  _NavDestination(
    location: '/approvals',
    label: 'Persetujuan',
    shortLabel: 'Setujui',
    icon: Icons.fact_check_outlined,
    selectedIcon: Icons.fact_check_rounded,
    branchIndex: 4,
  ),
  _NavDestination(
    location: '/settings',
    label: 'Pengaturan',
    shortLabel: 'Profil',
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings_rounded,
  ),
];

class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelectBranch(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final container = AppScope.of(context);
    final currentIndex = navigationShell.currentIndex;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > _wideBreakpoint;
        if (isWide) {
          return _WideScaffold(
            navigationShell: navigationShell,
            currentIndex: currentIndex,
            onSelectBranch: _onSelectBranch,
            container: container,
          );
        }
        return _MobileScaffold(
          navigationShell: navigationShell,
          currentIndex: currentIndex,
          onSelectBranch: _onSelectBranch,
          container: container,
          maxWidth: constraints.maxWidth,
        );
      },
    );
  }
}

class _MobileScaffold extends StatelessWidget {
  const _MobileScaffold({
    required this.navigationShell,
    required this.currentIndex,
    required this.onSelectBranch,
    required this.container,
    required this.maxWidth,
  });

  final StatefulNavigationShell navigationShell;
  final int currentIndex;
  final ValueChanged<int> onSelectBranch;
  final AppContainer container;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final mobileItems = _navDestinations
        .where((item) => item.branchIndex != null)
        .toList();
    final barWidth = (maxWidth - 24).clamp(280.0, 420.0);
    final appBarWidth = (maxWidth - 24).clamp(280.0, 520.0);

    // Outer Material Scaffold keeps ScaffoldMessenger SnackBars working cleanly.
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: ListenableBuilder(
        // ListenableBuilder must stay OUTSIDE LiquidGlassScaffold so
        // `bottomNavigationBar` is directly a `LiquidGlassTabBar` instance.
        listenable: container.approvalsVm,
        builder: (context, _) {
          final pendingCount = container.approvalsVm.pendingCount;
          final tabItems = mobileItems.map((item) {
            final isApprovals = item.branchIndex == 4;
            if (isApprovals) {
              return LiquidGlassTabBarItem(
                label: item.shortLabel,
                iconBuilder: (context, glyph) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: <Widget>[
                      Icon(
                        glyph.selected ? item.selectedIcon : item.icon,
                        size: glyph.size,
                        color: glyph.color,
                      ),
                      if (pendingCount > 0)
                        Positioned(
                          right: -8,
                          top: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            constraints: const BoxConstraints(minWidth: 16),
                            child: Text(
                              pendingCount > 9 ? '9+' : '$pendingCount',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              );
            }
            return LiquidGlassTabBarItem(
              icon: item.icon,
              selectedIcon: item.selectedIcon,
              label: item.shortLabel,
            );
          }).toList();

          return LiquidGlassScaffold(
            backgroundColor: AppColors.bg,
            safeArea: true,
            appBarTopMargin: 8,
            realTimeCapture: container.enableRealtimeGlass,
            appBar: LiquidGlassAppBar(
              width: appBarWidth,
              height: 54,
              centerTitle: false,
              horizontalPadding: 14,
              actionSpacing: 8,
              foregroundColor: AppColors.text,
              style: LiquidGlassAppBar.defaultStyle.copyWith(
                color: const Color(0xA6FFFFFF),
                blur: 3.5,
                refractionIndex: 1.15,
                refractionWidth: 14,
                shadow: const LiquidGlassShadow(blur: 18, opacity: 0.10),
              ),
              title: const Text(
                'SmartSpend',
                style: TextStyle(
                  fontFamily: AppTheme.fontFamily,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                  letterSpacing: -0.3,
                ),
              ),
              actions: <Widget>[
                Material(
                  color: AppColors.text,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => context.go('/transactions?tambah=1'),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.add_rounded,
                            size: 17,
                            color: Colors.white,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Tambah',
                            style: TextStyle(
                              fontFamily: AppTheme.fontFamily,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Pengaturan profil',
                  child: Semantics(
                    button: true,
                    label: 'Pengaturan profil',
                    child: Material(
                      color: const Color(0x33FFFFFF),
                      shape: const CircleBorder(
                        side: BorderSide(color: Color(0x88FFFFFF)),
                      ),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => context.push('/settings'),
                        child: const SizedBox(
                          width: 36,
                          height: 36,
                          child: Icon(
                            Icons.settings_outlined,
                            size: 19,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            bottomNavigationBar: LiquidGlassTabBar(
              width: barWidth,
              height: 68,
              margin: const EdgeInsets.only(bottom: 14),
              itemPadding: 4,
              selectedIndex: currentIndex,
              onChanged: onSelectBranch,
              style: LiquidGlassTabBar.defaultStyle.copyWith(
                color: const Color(0xA6FFFFFF),
                blur: 3.5,
                refractionIndex: 1.22,
                refractionWidth: 16,
                shadow: const LiquidGlassShadow(blur: 24, opacity: 0.14),
              ),
              itemStyle: const LiquidGlassTabItemStyle(
                selectedColor: AppColors.text,
                unselectedColor: AppColors.textMuted,
                iconSize: 21,
                underGlassIconSize: 23,
                labelFontSize: 10,
                underGlassLabelFontSize: 10,
                iconLabelGap: 1,
                selectedFontWeight: FontWeight.w700,
                unselectedFontWeight: FontWeight.w600,
              ),
              pillStyle: const LiquidGlassTabPillStyle(
                mode: LiquidGlassPillMode.both,
                animated: true,
                confineToBar: true,
                color: Color(0x240A1F4D),
              ),
              items: tabItems,
            ),
            body: navigationShell,
          );
        },
      ),
    );
  }
}

class _WideScaffold extends StatelessWidget {
  const _WideScaffold({
    required this.navigationShell,
    required this.currentIndex,
    required this.onSelectBranch,
    required this.container,
  });

  final StatefulNavigationShell navigationShell;
  final int currentIndex;
  final ValueChanged<int> onSelectBranch;
  final AppContainer container;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Row(
          children: <Widget>[
            // Left Frosted Liquid Glass Sidebar
            Container(
              width: 248,
              margin: const EdgeInsets.fromLTRB(12, 12, 6, 12),
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              decoration: BoxDecoration(
                color: const Color(0xB8FFFFFF),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xCCFFFFFF), width: 1.2),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x140A1F4D),
                    offset: Offset(0, 8),
                    blurRadius: 24,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Text(
                    'SmartSpend',
                    style: TextStyle(
                      fontFamily: AppTheme.fontFamily,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 18),
                  NeuButton(
                    label: 'Tambah Transaksi',
                    icon: Icons.add_rounded,
                    expand: true,
                    onPressed: () => context.go('/transactions?tambah=1'),
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: container.approvalsVm,
                      builder: (context, _) {
                        final pendingCount = container.approvalsVm.pendingCount;
                        return ListView(
                          children: _navDestinations.map((item) {
                            final isBranch = item.branchIndex != null;
                            final isActive =
                                isBranch && currentIndex == item.branchIndex;
                            final showBadge =
                                item.branchIndex == 4 && pendingCount > 0;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () {
                                    if (isBranch) {
                                      onSelectBranch(item.branchIndex!);
                                    } else {
                                      context.push(item.location);
                                    }
                                  },
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 180),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 11,
                                    ),
                                    decoration: isActive
                                        ? BoxDecoration(
                                            color: const Color(0x1F0A1F4D),
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                            border: Border.all(
                                              color: const Color(0x240A1F4D),
                                            ),
                                          )
                                        : null,
                                    child: Row(
                                      children: <Widget>[
                                        Icon(
                                          isActive
                                              ? item.selectedIcon
                                              : item.icon,
                                          size: 20,
                                          color: isActive
                                              ? AppColors.text
                                              : AppColors.textMuted,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            item.label,
                                            style: TextStyle(
                                              fontFamily: AppTheme.fontFamily,
                                              fontSize: 14.5,
                                              fontWeight: isActive
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                              color: isActive
                                                  ? AppColors.text
                                                  : AppColors.textMuted,
                                            ),
                                          ),
                                        ),
                                        if (showBadge)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.danger,
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              '$pendingCount',
                                              style: const TextStyle(
                                                fontFamily: AppTheme.fontFamily,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: container.authVm,
                    builder: (context, _) {
                      final profile = container.authVm.profile;
                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0x88FFFFFF),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xB8FFFFFF)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              profile?.displayName ?? 'Mahasiswa',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTheme.fontFamily,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.text,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Uang saku: ${formatRupiah(profile?.monthlyAllowance ?? 0)}',
                              style: AppTheme.tabularStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 10),
                            NeuButton(
                              label: 'Keluar',
                              icon: Icons.logout_rounded,
                              variant: NeuButtonVariant.ghost,
                              size: NeuButtonSize.sm,
                              expand: true,
                              onPressed: () => container.authVm.signOut(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: navigationShell,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
