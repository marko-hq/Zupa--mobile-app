import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../providers/prompt_provider.dart';
import '../../widgets/common/marko_button.dart';
import '../../widgets/common/error_snackbar.dart';

class PromptsScreen extends ConsumerStatefulWidget {
  const PromptsScreen({super.key});

  @override
  ConsumerState<PromptsScreen> createState() => _PromptsScreenState();
}

class _PromptsScreenState extends ConsumerState<PromptsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(promptProvider.notifier).loadPrompts();
    });
  }

  void _showAddPromptDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Save Prompt'),
        content: TextField(
          controller: ctrl,
          maxLines: 4,
          decoration: const InputDecoration(
            hintText: 'Enter prompt text...',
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
              final text = ctrl.text.trim();
              if (text.isEmpty) return;
              Navigator.pop(ctx);
              final success = await ref
                  .read(promptProvider.notifier)
                  .savePrompt(text);
              if (mounted) {
                if (success) {
                  showSuccessSnackbar(context, 'Prompt saved');
                } else {
                  showErrorSnackbar(
                      context,
                      ref.read(promptProvider).error ??
                          'Failed to save prompt');
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(promptProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Prompts'),
        actions: [
          if (state.canSaveMore)
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: _showAddPromptDialog,
            ),
        ],
      ),
      body: state.isLoading && state.prompts.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // Usage bar
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Text(
                        '${state.totalCount}/${state.limit} prompts',
                        style: theme.textTheme.bodySmall,
                      ),
                      const Spacer(),
                      if (!state.canSaveMore)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color:
                                kWarningColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Limit reached',
                            style: TextStyle(
                                fontSize: 11, color: kWarningColor),
                          ),
                        ),
                    ],
                  ),
                ),

                if (state.prompts.isEmpty)
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lightbulb_outline,
                            size: 48,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.3),
                          ),
                          const SizedBox(height: 16),
                          Text('No saved prompts',
                              style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          const Text(
                            'Save frequently used prompts for quick access',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          if (state.canSaveMore)
                            MarkoButton(
                              label: 'Add Prompt',
                              width: 160,
                              onPressed: _showAddPromptDialog,
                            ),
                        ],
                      ),
                    ),
                  )
                else
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: state.prompts.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final prompt = state.prompts[i];
                        return Dismissible(
                          key: Key(prompt.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            decoration: BoxDecoration(
                              color: kErrorColor,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.delete_outline,
                                color: Colors.white),
                          ),
                          onDismissed: (_) {
                            ref
                                .read(promptProvider.notifier)
                                .deletePrompt(prompt.id);
                            showSuccessSnackbar(context, 'Prompt deleted');
                          },
                          child: Card(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    prompt.displayName,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    prompt.promptText,
                                    style: theme.textTheme.bodySmall,
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                if (state.canSaveMore && state.prompts.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: MarkoButton(
                      label: 'Add Prompt',
                      variant: MarkoButtonVariant.secondary,
                      onPressed: _showAddPromptDialog,
                    ),
                  ),
              ],
            ),
    );
  }
}
