import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../models/workspace.dart';
import '../../providers/workspace_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common/zupa_button.dart';
import '../../widgets/common/error_snackbar.dart';

class WorkspacesScreen extends ConsumerStatefulWidget {
  const WorkspacesScreen({super.key});

  @override
  ConsumerState<WorkspacesScreen> createState() => _WorkspacesScreenState();
}

class _WorkspacesScreenState extends ConsumerState<WorkspacesScreen> {
  List<Workspace> _deletedWorkspaces = [];
  bool _showDeleted = false;
  bool _loadingDeleted = false;

  Future<void> _loadDeleted() async {
    setState(() => _loadingDeleted = true);
    try {
      final deleted = await ApiService().getDeletedWorkspaces();
      setState(() => _deletedWorkspaces = deleted);
    } catch (_) {}
    setState(() => _loadingDeleted = false);
  }

  Future<void> _restoreWorkspace(String id) async {
    try {
      await ApiService().restoreWorkspace(id);
      setState(() => _deletedWorkspaces.removeWhere((w) => w.id == id));
      ref.read(workspaceProvider.notifier).loadWorkspaces();
      if (mounted) showSuccessSnackbar(context, 'Workspace restored');
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workspaceProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workspaces'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              if (state.limits?.canCreate == true) {
                _showCreateDialog(context, ref);
              } else {
                final limits = state.limits;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      limits != null
                          ? 'You\'ve reached your limit of ${limits.maxAllowed} workspace(s) on the ${limits.tier} plan. Upgrade to create more.'
                          : 'Upgrade your plan to create more workspaces.',
                    ),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: state.isLoading && state.workspaces.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.workspaces.isEmpty
              ? _EmptyWorkspaces(
                  onCreate: () => _showCreateDialog(context, ref))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Limits display
                    if (state.limits != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          '${state.limits!.currentCount}/${state.limits!.maxAllowed} workspaces (${state.limits!.tier})',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: kTextMuted),
                        ),
                      ),

                    // Active workspaces
                    ...state.workspaces.map((ws) {
                      final isActive = state.activeWorkspace?.id == ws.id;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                kPrimaryColor.withValues(alpha: 0.2),
                            backgroundImage: ws.logoUrl != null
                                ? NetworkImage(ws.logoUrl!)
                                : null,
                            child: ws.logoUrl == null
                                ? Text(
                                    ws.name.substring(0, 1).toUpperCase(),
                                    style: const TextStyle(
                                      color: kPrimaryColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : null,
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(ws.name,
                                    style: theme.textTheme.titleMedium,
                                    overflow: TextOverflow.ellipsis),
                              ),
                              if (isActive) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: kSuccessColor.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text(
                                    'Active',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: kSuccessColor,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          subtitle: ws.industry != null
                              ? Text(ws.industry!)
                              : null,
                          trailing:
                              const Icon(Icons.chevron_right, size: 20),
                          onTap: () => context
                              .push('/settings/workspaces/${ws.id}'),
                        ),
                      );
                    }),

                    // Deleted workspaces section
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () {
                        setState(() => _showDeleted = !_showDeleted);
                        if (_showDeleted && _deletedWorkspaces.isEmpty) {
                          _loadDeleted();
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Icon(
                              _showDeleted
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              size: 20,
                              color: kTextMuted,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Deleted Workspaces',
                              style: theme.textTheme.bodySmall
                                  ?.copyWith(color: kTextMuted),
                            ),
                          ],
                        ),
                      ),
                    ),

                    if (_showDeleted) ...[
                      if (_loadingDeleted)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(
                              child: CircularProgressIndicator(
                                  strokeWidth: 2)),
                        )
                      else if (_deletedWorkspaces.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            'No deleted workspaces',
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: kTextMuted),
                          ),
                        )
                      else
                        ..._deletedWorkspaces.map((ws) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              color: kCardDark.withValues(alpha: 0.5),
                              child: ListTile(
                                leading: const Icon(Icons.delete_outline,
                                    color: kTextMuted),
                                title: Text(ws.name,
                                    style: const TextStyle(
                                        color: kTextMuted,
                                        decoration:
                                            TextDecoration.lineThrough)),
                                trailing: TextButton(
                                  onPressed: () =>
                                      _restoreWorkspace(ws.id),
                                  child: const Text('Restore'),
                                ),
                              ),
                            )),
                    ],
                  ],
                ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    final nameCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Workspace'),
        content: TextField(
          controller: nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Workspace Name',
            hintText: 'My Brand',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(ctx);
              try {
                final ws = await ApiService()
                    .createWorkspace({'name': name});
                // Reload workspaces list
                ref.read(workspaceProvider.notifier).loadWorkspaces();
                // Navigate to the new workspace detail page
                if (context.mounted) {
                  context.push('/settings/workspaces/${ws.id}');
                }
              } catch (e) {
                if (context.mounted) {
                  showErrorSnackbar(context, e.toString());
                }
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _EmptyWorkspaces extends StatelessWidget {
  final VoidCallback onCreate;

  const _EmptyWorkspaces({required this.onCreate});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.business_outlined,
              size: 56,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text('No Workspaces',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text(
              'Create a workspace to organize your brand context for better posts',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ZupaButton(label: 'Create Workspace', onPressed: onCreate),
          ],
        ),
      ),
    );
  }
}
