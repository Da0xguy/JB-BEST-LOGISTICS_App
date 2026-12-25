import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/auth_service.dart';
import '../widgets/ui.dart';
import 'customer_shell.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class WorkspaceTab {
  const WorkspaceTab(this.label, this.icon, this.activeIcon, this.body);

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final Widget body;
}

/// Navy header and optional bottom tabs, shared by the team workspaces.
class Workspace extends ConsumerStatefulWidget {
  const Workspace({
    super.key,
    required this.subtitle,
    required this.tabs,
  });

  final String subtitle;
  final List<WorkspaceTab> tabs;

  @override
  ConsumerState<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends ConsumerState<Workspace> {
  int _index = 0;
  final _opened = {0};

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider).user;
    final tabs = widget.tabs;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: Scaffold(
        body: Column(
          children: [
            Container(
              width: double.infinity,
              color: AppColors.navy,
              child: SafeArea(
                bottom: false,
                child: Centered(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 10, 16),
                    child: Row(
                      children: [
                        const LogoTile(size: 44),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tabs.length == 1
                                    ? 'Hi, ${user?.firstName ?? 'there'}'
                                    : tabs[_index].label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.display(23,
                                    color: Colors.white,
                                    weight: FontWeight.w600),
                              ),
                              Text(widget.subtitle,
                                  style: AppText.body(13.5,
                                      color: AppColors.navy200)),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Contact support',
                          onPressed: () => showSupport(context),
                          icon: const Icon(Icons.support_agent_rounded,
                              color: Colors.white),
                        ),
                        IconButton(
                          tooltip: 'Sign out',
                          onPressed: () =>
                              ref.read(authProvider.notifier).logout(),
                          icon: const Icon(Icons.logout_rounded,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: IndexedStack(
                  index: _index,
                  sizing: StackFit.expand,
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      // Tabs load the first time they are opened.
                      TickerMode(
                        enabled: i == _index,
                        child: _opened.contains(i)
                            ? tabs[i].body
                            : const SizedBox.shrink(),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: tabs.length == 1
            ? null
            : NavBar(
                children: [
                  for (var i = 0; i < tabs.length; i++)
                    Expanded(
                      child: NavTab(
                        icon: tabs[i].icon,
                        activeIcon: tabs[i].activeIcon,
                        label: tabs[i].label,
                        selected: i == _index,
                        onTap: () => setState(() {
                          _index = i;
                          _opened.add(i);
                        }),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Refreshes [provider] and waits for it, for pull to refresh.
Future<void> refreshAll(WidgetRef ref, List<FutureProvider<Object?>> all) async {
  for (final provider in all) {
    ref.invalidate(provider);
  }
  try {
    await Future.wait([for (final provider in all) ref.read(provider.future)]);
  } catch (_) {}
}
