import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/workspace.dart';
import '../../providers/workspace_provider.dart';
import '../../widgets/common/trial_banner.dart';

class ShellScreen extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const ShellScreen({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Column(
        children: [
          const TrialBanner(),
          _WorkspaceSwitcherBar(ref: ref),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'Generate',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_outline),
            selectedIcon: Icon(Icons.bookmark),
            label: 'My Posts',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class _WorkspaceSwitcherBar extends StatelessWidget {
  final WidgetRef ref;

  const _WorkspaceSwitcherBar({required this.ref});

  @override
  Widget build(BuildContext context) {
    final workspaceState = ref.watch(workspaceProvider);
    final workspaces = workspaceState.workspaces;
    final active = workspaceState.activeWorkspace;
    final theme = Theme.of(context);

    if (workspaces.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outline.withValues(alpha: 0.2),
          ),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              if (active?.logoUrl != null)
                CircleAvatar(
                  radius: 14,
                  backgroundImage: NetworkImage(active!.logoUrl!),
                )
              else
                CircleAvatar(
                  radius: 14,
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.2),
                  child: Text(
                    active?.name.substring(0, 1).toUpperCase() ?? 'W',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              if (workspaces.length == 1)
                Text(
                  active?.name ?? 'Workspace',
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                )
              else
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: active?.id,
                      isDense: true,
                      items: workspaces
                          .map((w) => DropdownMenuItem(
                                value: w.id,
                                child: Text(
                                  w.name,
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontSize: 14),
                                ),
                              ))
                          .toList(),
                      onChanged: (id) {
                        if (id != null && id != active?.id) {
                          ref
                              .read(workspaceProvider.notifier)
                              .activateWorkspace(id);
                        }
                      },
                      icon: const Icon(Icons.expand_more, size: 18),
                    ),
                  ),
                ),
              const Spacer(),
              _WorkspaceBadge(workspace: active),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspaceBadge extends StatelessWidget {
  final Workspace? workspace;

  const _WorkspaceBadge({this.workspace});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
