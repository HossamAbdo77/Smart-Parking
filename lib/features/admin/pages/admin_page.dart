import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/app_language.dart';
import '../../../core/utils/app_text.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/floating_tab_bar.dart';
import '../../../models/app_user.dart';
import '../../../services/app_data_providers.dart';
import '../../auth/controllers/auth_controller.dart';
import 'admin_providers.dart';
import '../controllers/admin_controller.dart';
import 'tabs/logs_tab.dart';
import 'tabs/locations_tab.dart';
import 'tabs/overview_tab.dart';
import 'tabs/pending_tab.dart';
import 'tabs/reservations_tab.dart';
import 'tabs/suspicious_tab.dart';
import 'tabs/gate_tab.dart';
import 'tabs/rfid_tab.dart';
import 'tabs/users_tab.dart';
import 'tabs/wallets_tab.dart';

class AdminPage extends ConsumerStatefulWidget {
  const AdminPage({super.key});

  @override
  ConsumerState<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends ConsumerState<AdminPage> {
  Future<void> _signOut() async {
    await ref.read(authControllerProvider.notifier).signOut();
    if (!mounted) return;
    context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final AdminState state = ref.watch(adminControllerProvider);
    final currentUserAsync = ref.watch(currentUserProfileProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return currentUserAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) =>
          Scaffold(body: Center(child: Text(e.toString()))),
      data: (AppUser? me) {
        if (me == null || !me.isAdmin) {
          return Scaffold(
            body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('⛔', style: TextStyle(fontSize: 48)),
                const SizedBox(height: 12),
                Text(
                  t(language: lang, ar: 'غير مصرح لك بالدخول.', en: 'Access denied.'),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                CustomButton(
                  text: t(language: lang, ar: '← العودة للداشبورد', en: '← Back to Dashboard'),
                  isFullWidth: false,
                  onPressed: () => context.go('/dashboard'),
                ),
              ]),
            ),
          );
        }

        final bool wide = MediaQuery.of(context).size.width >= 900;
        final int selectedTab =
            state.tabIndex.clamp(0, AdminTab.values.length - 1);

        return Scaffold(
          appBar: AppBar(
            title: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/images/2.png',
                  width: 30, height: 30,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 8),
              Text(t(language: lang, ar: 'لوحة الإدارة', en: 'Admin Panel')),
            ]),
            actions: [
              TextButton(
                onPressed: () {
                  final cur = ref.read(languageProvider);
                  ref.read(languageProvider.notifier).state =
                      cur == AppLanguage.ar ? AppLanguage.en : AppLanguage.ar;
                },
                child: Text(
                  lang == AppLanguage.ar ? 'EN' : 'AR',
                  style: TextStyle(
                      color: colorScheme.primary, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                onPressed: () => context.go('/dashboard'),
                icon: const Icon(Icons.home_outlined),
                tooltip: t(language: lang, ar: 'الداشبورد', en: 'Dashboard'),
              ),
              IconButton(
                onPressed: _signOut,
                icon: const Icon(Icons.logout),
                tooltip: t(language: lang, ar: 'خروج', en: 'Sign out'),
              ),
              if (state.loading)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.primary),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: Stack(
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(bottom: 76),
                  child: wide
                      ? Row(children: <Widget>[
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildActiveTab(selectedTab, lang, me),
                          ),
                        ])
                      : _buildActiveTab(selectedTab, lang, me),
                ),
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: FloatingTabBar(
                    selectedIndex: selectedTab,
                    items: AdminTab.values.map((AdminTab tab) =>
                      FloatingTabItem(
                        icon: tab.icon,
                        activeIcon: tab.activeIcon,
                        label: t(language: lang, ar: tab.ar, en: tab.en),
                      ),
                    ).toList(),
                    onDestinationSelected: (int i) =>
                      ref.read(adminControllerProvider.notifier).setTab(i),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveTab(int selectedTab, AppLanguage lang, AppUser me) {
    final AdminTab tab = AdminTab.values[selectedTab.clamp(0, AdminTab.values.length - 1)];
    switch (tab) {
      case AdminTab.overview:
        return const OverviewTab();
      case AdminTab.users:
        return const UsersTab();
      case AdminTab.pending:
        return const PendingTab();
      case AdminTab.reservations:
        return const ReservationsTab();
      case AdminTab.wallets:
        return const WalletsTab();
      case AdminTab.suspicious:
        return const SuspiciousTab();
      case AdminTab.rfidCards:
        return const RfidTab();
      case AdminTab.gate:
        return const GateTab();
      case AdminTab.locations:
        return const LocationsTab();
      case AdminTab.logs:
        return const LogsTab();
    }
  }
}
