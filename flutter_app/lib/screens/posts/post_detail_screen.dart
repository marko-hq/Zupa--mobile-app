import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants.dart';
import '../../models/post.dart';
import '../../providers/posts_provider.dart';
import '../../utils/extensions.dart';
import '../../widgets/common/error_snackbar.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  final String postId;

  const PostDetailScreen({super.key, required this.postId});

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  SavedPost? _post;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPost();
  }

  void _loadPost() {
    final posts = ref.read(postsProvider).posts;
    try {
      _post = posts.firstWhere((p) => p.id == widget.postId);
    } catch (_) {}
    setState(() => _isLoading = false);
  }

  void _copy() {
    if (_post == null) return;
    final text =
        '${_post!.content}\n\n${_post!.hashtags.map((h) => '#$h').join(' ')}';
    Clipboard.setData(ClipboardData(text: text));
    showSuccessSnackbar(context, 'Copied to clipboard');
  }

  void _share() {
    if (_post == null) return;
    final text =
        '${_post!.content}\n\n${_post!.hashtags.map((h) => '#$h').join(' ')}';
    SharePlus.instance.share(ShareParams(text: text));
  }

  Future<void> _toggleFavorite() async {
    if (_post == null) return;
    await ref
        .read(postsProvider.notifier)
        .toggleFavorite(_post!.id, !_post!.isFavorited);
    _loadPost();
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(foregroundColor: kErrorColor),
              child: const Text('Delete')),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(postsProvider.notifier).deletePost(widget.postId);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_post == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Post not found')),
      );
    }

    final post = _post!;
    final platformColor = kPlatformColors[post.platform] ?? kPrimaryColor;

    return Scaffold(
      appBar: AppBar(
        title: Text(kPlatformLabels[post.platform] ?? post.platform),
        actions: [
          IconButton(
            icon: Icon(
              post.isFavorited ? Icons.favorite : Icons.favorite_outline,
              color: post.isFavorited ? kErrorColor : null,
            ),
            onPressed: _toggleFavorite,
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'delete') _delete();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Platform badge
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: platformColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    kPlatformIcons[post.platform] ?? Icons.public,
                    size: 14,
                    color: platformColor,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    kPlatformLabels[post.platform] ?? post.platform,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: platformColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Content
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  post.content,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.6),
                ),
              ),
            ),

            // Hashtags
            if (post.hashtags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: post.hashtags.map((tag) {
                  return GestureDetector(
                    onTap: () => Clipboard.setData(
                        ClipboardData(text: '#$tag')),
                    child: Text(
                      '#$tag',
                      style: const TextStyle(
                        fontSize: 14,
                        color: kPrimaryColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],

            // Metadata
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  if (post.toneUsed != null)
                    _MetaRow(
                        label: 'Tone',
                        value: post.toneUsed!),
                  _MetaRow(
                      label: 'Saved',
                      value: post.createdAt.relativeTime),
                  if (post.principlesUsed.isNotEmpty)
                    _MetaRow(
                      label: 'Principles',
                      value: post.principlesUsed.join(', '),
                    ),
                ],
              ),
            ),

            // Explanation
            if (post.explanation != null && post.explanation!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.psychology_outlined, size: 18),
                          const SizedBox(width: 8),
                          Text('Why This Works',
                              style: theme.textTheme.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        post.explanation!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                          color: cs.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),

            // Action buttons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _copy,
                    icon: const Icon(Icons.copy_outlined, size: 18),
                    label: const Text('Copy'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _share,
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Share'),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetaRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context)
                        .colorScheme
                        .onSurface
                        .withValues(alpha: 0.5),
                  ),
            ),
          ),
          Expanded(
            child: Text(value,
                style: Theme.of(context).textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
