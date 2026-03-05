import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/generate.dart';
import '../../models/workspace.dart';
import '../../providers/posts_provider.dart';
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
          const _WorkspaceSwitcherBar(),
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

class _WorkspaceSwitcherBar extends ConsumerWidget {
  const _WorkspaceSwitcherBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspaceState = ref.watch(workspaceProvider);
    final workspaces = workspaceState.workspaces;
    final active = workspaceState.activeWorkspace;
    final theme = Theme.of(context);
    final history = ref.watch(generationProvider.select((s) => s.history));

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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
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
            if (history.isNotEmpty) _HistoryDropdown(history: history),
          ],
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
