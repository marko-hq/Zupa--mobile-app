import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/generate.dart';
import '../../models/workspace.dart';
import '../../providers/posts_provider.dart';
import '../../providers/workspace_provider.dart';
import '../../core/constants.dart';
import '../../widgets/common/trial_banner.dart';

void _showWorkspaceSwitcher(
  BuildContext context,
  WidgetRef ref,
  List<Workspace> workspaces,
  Workspace? active,
) {
  final theme = Theme.of(context);
  final limits = ref.read(workspaceProvider).limits;

  showModalBottomSheet(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Workspaces',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                if (limits != null)
                  Text(
                    '${limits.currentCount}/${limits.maxAllowed}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: kTextMuted),
                  ),
              ],
            ),
          ),
          const Divider(),

          if (workspaces.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No workspaces yet. Create one to get started.',
                textAlign: TextAlign.center,
                style: TextStyle(color: kTextMuted),
              ),
            )
          else
            ...workspaces.map((w) {
              final isActive = w.id == active?.id;
              return ListTile(
                leading: CircleAvatar(
                  radius: 18,
                  backgroundImage:
                      w.logoUrl != null ? NetworkImage(w.logoUrl!) : null,
                  backgroundColor: kBorderDark,
                  child: w.logoUrl == null
                      ? Text(w.name.substring(0, 1).toUpperCase(),
                          style: const TextStyle(fontSize: 14))
                      : null,
                ),
                title: Text(w.name),
                subtitle: w.industry != null
                    ? Text(w.industry!, style: const TextStyle(fontSize: 12))
                    : null,
                trailing: isActive
                    ? const Icon(Icons.check_circle,
                        color: kSuccessColor, size: 20)
                    : null,
                selected: isActive,
                onTap: () {
                  Navigator.pop(ctx);
                  if (!isActive) {
                    ref
                        .read(workspaceProvider.notifier)
                        .activateWorkspace(w.id);
                  }
                },
              );
            }),

          const Divider(),

          // Edit current workspace
          if (active != null)
            ListTile(
              leading: const CircleAvatar(
                radius: 18,
                backgroundColor: kBorderDark,
                child: Icon(Icons.edit, size: 18),
              ),
              title: const Text('Edit Current Workspace'),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/settings/workspaces/${active.id}');
              },
            ),

          // Create new
          if (limits?.canCreate != false)
            ListTile(
              leading: const CircleAvatar(
                radius: 18,
                backgroundColor: kBorderDark,
                child: Icon(Icons.add, size: 18),
              ),
              title: const Text('Create New Workspace'),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/settings/workspaces');
              },
            ),

          // Manage
          ListTile(
            leading: const CircleAvatar(
              radius: 18,
              backgroundColor: kBorderDark,
              child: Icon(Icons.settings, size: 18),
            ),
            title: const Text('Manage Workspaces'),
            onTap: () {
              Navigator.pop(ctx);
              context.push('/settings/workspaces');
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

class ShellScreen extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const ShellScreen({super.key, required this.navigationShell});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Column(
        children: [
          const TrialBanner(),
          const _WorkspaceSwitcherBar(),
          const _StandaloneHistoryBar(),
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
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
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

class _WorkspaceSwitcherBar extends ConsumerWidget {
  const _WorkspaceSwitcherBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspaceState = ref.watch(workspaceProvider);
    final workspaces = workspaceState.workspaces;
    final active = workspaceState.activeWorkspace;
    final theme = Theme.of(context);
    final history = ref.watch(generationProvider.select((s) => s.history));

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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => _showWorkspaceSwitcher(context, ref, workspaces, active),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            active?.name ?? 'No Workspace',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (active?.industry != null)
                            Text(
                              active!.industry!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: kTextMuted,
                                fontSize: 11,
                              ),
                              overflow: TextOverflow.ellipsis,
                            )
                          else if (workspaces.isEmpty)
                            Text(
                              'Tap to set up a workspace',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: kTextMuted,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Icon(Icons.unfold_more, size: 18, color: kTextMuted),
                  ],
                ),
              ),
            ),
            if (history.isNotEmpty) _HistoryDropdown(history: history),
          ],
        ),
      ),
    );
  }
}

/// Standalone history bar is no longer needed since workspace bar always shows
/// and includes history. Keeping as a no-op for router compatibility.
class _StandaloneHistoryBar extends StatelessWidget {
  const _StandaloneHistoryBar();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _HistoryDropdown extends ConsumerStatefulWidget {
  final List<GenerationHistoryEntry> history;
  const _HistoryDropdown({required this.history});

  @override
  ConsumerState<_HistoryDropdown> createState() => _HistoryDropdownState();
}

class _HistoryDropdownState extends ConsumerState<_HistoryDropdown> {
  bool _isExpanded = false;

  void _onTapEntry(GenerationHistoryEntry entry) {
    setState(() => _isExpanded = false);
    ref.read(generationProvider.notifier).restoreFromHistory(entry);
    final location = GoRouterState.of(context).uri.path;
    if (location != '/generate/result') {
      context.push('/generate/result');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Divider(height: 1, color: theme.colorScheme.outline.withValues(alpha: 0.2)),
        InkWell(
          onTap: () => setState(() => _isExpanded = !_isExpanded),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(children: [
              Icon(Icons.history, size: 14, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Text(
                'Recent generations',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Icon(
                _isExpanded ? Icons.expand_less : Icons.expand_more,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ]),
          ),
        ),
        if (_isExpanded)
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.history.length,
            separatorBuilder: (_, __) => Divider(
              height: 1,
              indent: 16,
              color: theme.colorScheme.outline.withValues(alpha: 0.15),
            ),
            itemBuilder: (_, i) => _HistoryItem(
              entry: widget.history[i],
              onTap: () => _onTapEntry(widget.history[i]),
            ),
          ),
      ],
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final GenerationHistoryEntry entry;
  final VoidCallback onTap;
  const _HistoryItem({required this.entry, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prompt = entry.promptText.length > 40
        ? '${entry.promptText.substring(0, 40)}…'
        : entry.promptText;
    final platformLabel = entry.platforms.length == 1
        ? entry.platforms.first
        : '${entry.platforms.length} platforms';
    final diff = DateTime.now().difference(entry.timestamp);
    final relTime = diff.inSeconds < 60
        ? 'just now'
        : diff.inMinutes < 60
            ? '${diff.inMinutes}m ago'
            : diff.inHours < 24
                ? '${diff.inHours}h ago'
                : '${diff.inDays}d ago';

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(children: [
          Icon(Icons.auto_awesome_outlined, size: 14,
              color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  prompt,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$platformLabel · $relTime',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, size: 14,
              color: theme.colorScheme.onSurfaceVariant),
        ]),
      ),
    );
  }
}
