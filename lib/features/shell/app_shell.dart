import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n/translations.dart';
import '../../core/theme/brand.dart';
import '../../models/user.dart';
import '../auth/auth_controller.dart';

/// One place in the navigation bar.
class _Destination {
  const _Destination({
    required this.icon,
    required this.selectedIcon,
    required this.labelKey,
    required this.visibleTo,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String labelKey;

  /// Who sees this tab. The server enforces the same rules on every request —
  /// this only decides what is worth showing, and is never the thing standing
  /// between a role and data it should not have.
  final bool Function(User) visibleTo;
}

/// The tabs, in the order the web app lists them in its sidebar.
const _destinations = <_Destination>[
  _Destination(
    icon: Icons.today_outlined,
    selectedIcon: Icons.today,
    labelKey: 'nav.myQueue',
    // The one screen a media buyer has no use for: they own no leads.
    visibleTo: _agentsAndLeaders,
  ),
  _Destination(
    icon: Icons.people_alt_outlined,
    selectedIcon: Icons.people_alt,
    labelKey: 'nav.leads',
    visibleTo: _everyone,
  ),
  _Destination(
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights,
    labelKey: 'nav.dashboard',
    visibleTo: _branchWide,
  ),
  _Destination(
    icon: Icons.campaign_outlined,
    selectedIcon: Icons.campaign,
    labelKey: 'nav.platforms',
    visibleTo: _platformManagers,
  ),
  _Destination(
    icon: Icons.settings_outlined,
    selectedIcon: Icons.settings,
    labelKey: 'nav.settings',
    visibleTo: _everyone,
  ),
];

bool _everyone(User _) => true;
bool _agentsAndLeaders(User u) => !u.isMediaBuyer;
bool _branchWide(User u) => u.seesBranch;
bool _platformManagers(User u) => u.managesPlatforms;

/// The signed-in frame: a bottom bar and whatever screen it selects.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    if (user == null) return const SizedBox.shrink();

    final visible = _destinations.where((d) => d.visibleTo(user)).toList();
    // A role change between sessions can shorten the list under a saved
    // index, so clamp rather than crash on a stale position.
    final index = _index.clamp(0, visible.length - 1);

    return Scaffold(
      appBar: AppBar(
        title: Text(context.t(visible[index].labelKey)),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            tooltip: context.t('nav.notifications'),
            onPressed: () {},
          ),
          _AccountButton(user: user),
          const SizedBox(width: 4),
        ],
      ),
      body: _PhaseOnePlaceholder(user: user, section: context.t(visible[index].labelKey)),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final d in visible)
            NavigationDestination(
              icon: Icon(d.icon),
              selectedIcon: Icon(d.selectedIcon),
              label: context.t(d.labelKey),
            ),
        ],
      ),
    );
  }
}

class _AccountButton extends ConsumerWidget {
  const _AccountButton({required this.user});

  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<String>(
      tooltip: user.name,
      icon: CircleAvatar(
        radius: 15,
        backgroundColor: Brand.shade100,
        child: Text(
          _initial(user.name),
          style: const TextStyle(fontFamily: 'Cairo', fontSize: 13, color: Brand.primary),
        ),
      ),
      onSelected: (value) {
        if (value == 'signOut') ref.read(authControllerProvider.notifier).signOut();
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          enabled: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(user.name, style: Theme.of(context).textTheme.titleMedium),
              Text(
                context.t('roles.${user.role.wire}'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: 'signOut',
          child: Row(
            children: [
              const Icon(Icons.logout, size: 18, color: Brand.danger),
              const SizedBox(width: 10),
              Text(context.t('auth.signOut'), style: const TextStyle(color: Brand.danger)),
            ],
          ),
        ),
      ],
    );
  }

  /// The first letter of the personal name.
  ///
  /// Names here carry their job title — "Sales Agent رجب", "Mr. علي" — so
  /// taking the first character of the string would put an M or an S on every
  /// avatar. The same rule the web app applies in format.js.
  static String _initial(String name) {
    const titles = {
      'mr', 'mrs', 'ms', 'dr', 'eng', 'team', 'leader', 'media', 'buyer', 'sales', 'agent', 'admin',
    };
    for (final part in name.split(RegExp(r'\s+'))) {
      final cleaned = part.replaceAll(RegExp(r'[.،,]'), '').toLowerCase();
      if (cleaned.isEmpty || titles.contains(cleaned)) continue;
      return part.characters.first;
    }
    return name.isEmpty ? '؟' : name.characters.first;
  }
}

/// Stands in for the screens phases 2 to 5 will fill.
///
/// It shows who is signed in and which section was tapped, which is what
/// phase 1 set out to prove: the session is real, the role is understood,
/// and the navigation reflects it.
class _PhaseOnePlaceholder extends StatelessWidget {
  const _PhaseOnePlaceholder({required this.user, required this.section});

  final User user;
  final String section;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.construction_outlined, size: 44, color: Brand.inkMuted),
            const SizedBox(height: 16),
            Text(section, style: text.headlineMedium, textAlign: TextAlign.center),
            const SizedBox(height: 10),
            Text(
              context.t('app.comingSoon'),
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(user.name, style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(context.t('roles.${user.role.wire}'), style: text.bodySmall),
                    if (user.branch != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        user.branch!.label(Localizations.localeOf(context).languageCode),
                        style: text.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
