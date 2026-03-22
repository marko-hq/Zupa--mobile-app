import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../providers/content_ideas_provider.dart';
import '../../providers/prompt_provider.dart';
import '../../widgets/common/error_snackbar.dart';

class ContentIdeasWidget extends ConsumerStatefulWidget {
  final void Function(String prompt) onInsertPrompt;

  const ContentIdeasWidget({super.key, required this.onInsertPrompt});

  @override
  ConsumerState<ContentIdeasWidget> createState() => _ContentIdeasWidgetState();
}

class _ContentIdeasWidgetState extends ConsumerState<ContentIdeasWidget> {
  String? _savingId;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(contentIdeasProvider.notifier).loadIdeas());
  }

  Future<void> _handleSave(ContentIdea idea) async {
    setState(() => _savingId = idea.id);
    try {
      final saved = await ref
          .read(promptProvider.notifier)
          .savePrompt(idea.structuredPrompt);
      if (mounted) {
        if (saved) {
          showSuccessSnackbar(context, 'Prompt saved');
        }
      }
    } catch (_) {
      if (mounted) showErrorSnackbar(context, 'Failed to save prompt');
    } finally {
      if (mounted) setState(() => _savingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(contentIdeasProvider);
    final theme = Theme.of(context);

    // Don't render if nothing to show
    if (!state.isLoading && state.ideas.isEmpty && state.error == null) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Row(
          children: [
            const Icon(Icons.auto_awesome, size: 16, color: Color(0xFF8B5CF6)),
            const SizedBox(width: 6),
            Text(
              'Content Ideas',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            if (state.ideas.isNotEmpty)
              TextButton.icon(
                onPressed: state.isRefreshing || state.refreshesRemaining <= 0
                    ? null
                    : () => ref.read(contentIdeasProvider.notifier).refresh(),
                icon: SizedBox(
                  width: 14,
                  height: 14,
                  child: state.isRefreshing
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : const Icon(Icons.refresh, size: 14),
                ),
                label: Text(
                  'Refresh (${state.refreshesRemaining} left)',
                  style: const TextStyle(fontSize: 12),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF8B5CF6),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  visualDensity: VisualDensity.compact,
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),

        // Loading skeleton
        if (state.isLoading)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Generating ideas, please wait...',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF8B5CF6),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 150,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: 3,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, __) => _SkeletonCard(),
                ),
              ),
            ],
          ),

        // Error
        if (state.error != null && !state.isLoading)
          Row(
            children: [
              Expanded(
                child: Text(
                  state.error!,
                  style: theme.textTheme.bodySmall?.copyWith(color: kErrorColor),
                ),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(contentIdeasProvider.notifier).loadIdeas(),
                child: const Text('Retry'),
              ),
            ],
          ),

        // Ideas carousel
        if (state.ideas.isNotEmpty && !state.isLoading)
          SizedBox(
            height: 200,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              itemCount: state.ideas.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final idea = state.ideas[index];
                return _IdeaCard(
                  idea: idea,
                  isSaving: _savingId == idea.id,
                  onUse: () => widget.onInsertPrompt(idea.structuredPrompt),
                  onSave: () => _handleSave(idea),
                );
              },
            ),
          )
        else if (!state.isLoading && state.ideas.isEmpty && state.error == null)
          // Show nothing — the early return handles this
          const SizedBox.shrink(),

        const SizedBox(height: 16),
      ],
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 16,
            width: 180,
            decoration: BoxDecoration(
              color: kBorderDark,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            height: 12,
            width: double.infinity,
            decoration: BoxDecoration(
              color: kBorderDark,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 12,
            width: 160,
            decoration: BoxDecoration(
              color: kBorderDark,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                height: 20,
                width: 56,
                decoration: BoxDecoration(
                  color: kBorderDark,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                height: 20,
                width: 64,
                decoration: BoxDecoration(
                  color: kBorderDark,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IdeaCard extends StatelessWidget {
  final ContentIdea idea;
  final bool isSaving;
  final VoidCallback onUse;
  final VoidCallback onSave;

  const _IdeaCard({
    required this.idea,
    required this.isSaving,
    required this.onUse,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: 260,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCardDark,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: kBorderDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Headline
          Text(
            idea.headline,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),

          // Description
          Text(
            idea.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(color: kTextMuted),
          ),
          const Spacer(),

          // Tags
          if (idea.tags.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 4,
              runSpacing: 4,
              children: idea.tags.take(3).map((tag) {
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C3AED).withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    tag,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFFB794F6),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          // Actions
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                height: 30,
                child: ElevatedButton.icon(
                  onPressed: onUse,
                  icon: const Icon(Icons.arrow_forward, size: 14),
                  label: const Text('Use', style: TextStyle(fontSize: 12)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7C3AED),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 30,
                child: OutlinedButton.icon(
                  onPressed: isSaving ? null : onSave,
                  icon: const Icon(Icons.bookmark_add_outlined, size: 14),
                  label: const Text('Save', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    side: const BorderSide(color: kBorderDark),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
