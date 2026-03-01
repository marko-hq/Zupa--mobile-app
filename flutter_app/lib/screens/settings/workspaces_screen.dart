import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../providers/workspace_provider.dart';
import '../../widgets/common/marko_button.dart';
import '../../widgets/common/error_snackbar.dart';

class WorkspacesScreen extends ConsumerWidget {
  const WorkspacesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(workspaceProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Workspaces'),
        actions: [
          if (state.limits?.canCreate == true)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: () => _showCreateDialog(context, ref),
            ),
        ],
      ),
      body: state.isLoading && state.workspaces.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : state.workspaces.isEmpty
              ? _EmptyWorkspaces(onCreate: () => _showCreateDialog(context, ref))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.workspaces.length,
                  itemBuilder: (context, i) {
                    final ws = state.workspaces[i];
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
                            Text(ws.name,
                                style: theme.textTheme.titleMedium),
                            if (isActive) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: kPrimaryColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'Active',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: kPrimaryColor,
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
                        trailing: const Icon(Icons.chevron_right, size: 20),
                        onTap: () =>
                            context.push('/settings/workspaces/${ws.id}'),
                      ),
                    );
                  },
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
              await ref
                  .read(workspaceProvider.notifier)
                  .createWorkspace({'name': name});
              if (context.mounted) {
                showSuccessSnackbar(context, 'Workspace created');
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
            MarkoButton(label: 'Create Workspace', onPressed: onCreate),
          ],
        ),
      ),
    );
  }
}
