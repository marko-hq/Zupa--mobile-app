import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants.dart';
import '../../models/generate.dart';
import '../../widgets/common/error_snackbar.dart';

class PostCard extends StatefulWidget {
  final PlatformPostWithVariations post;
  final int selectedVariationIndex;
  final void Function(int) onVariationChanged;
  final void Function(PostVariation variation)? onSave;
  final bool isSaving;

  const PostCard({
    super.key,
    required this.post,
    required this.selectedVariationIndex,
    required this.onVariationChanged,
    this.onSave,
    this.isSaving = false,
  });

  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> {
  bool _saved = false;

  PostVariation get _currentVariation =>
      widget.post.variations[widget.selectedVariationIndex];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final platform = widget.post.platform;
    final color = kPlatformColors[platform] ?? kPrimaryColor;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        kPlatformIcons[platform] ?? Icons.public,
                        size: 14,
                        color: color,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        kPlatformLabels[platform] ?? platform,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (widget.post.toneUsed.isNotEmpty)
                  Text(
                    widget.post.toneUsed,
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),

            // Variation selector
            if (widget.post.variations.length > 1) ...[
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(
                    widget.post.variations.length,
                    (i) => Padding(
                      padding: EdgeInsets.only(
                          right: i < widget.post.variations.length - 1 ? 8 : 0),
                      child: GestureDetector(
                        onTap: () => widget.onVariationChanged(i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: i == widget.selectedVariationIndex
                                ? kPrimaryColor.withValues(alpha: 0.15)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: i == widget.selectedVariationIndex
                                  ? kPrimaryColor
                                  : cs.outline.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            _hookLabel(
                                widget.post.variations[i].hookType, i),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: i == widget.selectedVariationIndex
                                  ? kPrimaryColor
                                  : cs.onSurface.withValues(alpha: 0.6),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 12),

            // Content
            Text(
              _currentVariation.content,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.6,
                color: cs.onSurface.withValues(alpha: 0.9),
              ),
            ),

            // Hashtags
            if (_currentVariation.hashtags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: _currentVariation.hashtags.map((tag) {
                  return Text(
                    '#$tag',
                    style: TextStyle(
                      fontSize: 13,
                      color: kPrimaryColor.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w500,
                    ),
                  );
                }).toList(),
              ),
            ],

            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),

            // Actions
            Row(
              children: [
                _ActionButton(
                  icon: Icons.copy_outlined,
                  label: 'Copy',
                  onTap: () => _copy(context),
                ),
                const SizedBox(width: 8),
                _ActionButton(
                  icon: Icons.share_outlined,
                  label: 'Share',
                  onTap: _share,
                ),
                const Spacer(),
                _SaveButton(
                  saved: _saved,
                  isSaving: widget.isSaving,
                  onTap: widget.onSave == null
                      ? null
                      : () async {
                          if (_saved) return;
                          widget.onSave!(_currentVariation);
                          setState(() => _saved = true);
                          showSuccessSnackbar(context, 'Post saved!');
                        },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _hookLabel(String hookType, int index) {
    switch (hookType) {
      case 'bold_statement':
        return 'Bold';
      case 'question_hook':
        return 'Question';
      case 'story_scenario':
        return 'Story';
      default:
        return 'V${index + 1}';
    }
  }

  void _copy(BuildContext context) {
    final text =
        '${_currentVariation.content}\n\n${_currentVariation.hashtags.map((h) => '#$h').join(' ')}';
    Clipboard.setData(ClipboardData(text: text));
    showSuccessSnackbar(context, 'Copied to clipboard');
  }

  void _share() {
    final text =
        '${_currentVariation.content}\n\n${_currentVariation.hashtags.map((h) => '#$h').join(' ')}';
    SharePlus.instance.share(ShareParams(text: text));
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: Theme.of(context)
                .colorScheme
                .outline
                .withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  final bool saved;
  final bool isSaving;
  final VoidCallback? onTap;

  const _SaveButton({
    required this.saved,
    required this.isSaving,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isSaving) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            saved ? Icons.bookmark : Icons.bookmark_outline,
            size: 20,
            color: saved ? kPrimaryColor : null,
          ),
          const SizedBox(width: 4),
          Text(
            saved ? 'Saved' : 'Save',
            style: TextStyle(
              fontSize: 13,
              color: saved ? kPrimaryColor : null,
              fontWeight: saved ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}
