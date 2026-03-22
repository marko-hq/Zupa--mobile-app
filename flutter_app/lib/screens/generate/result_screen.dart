import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants.dart';
import '../../models/generate.dart';
import '../../providers/posts_provider.dart';
import '../../providers/workspace_provider.dart';
import '../../widgets/common/error_snackbar.dart';
import '../../widgets/generate/post_card.dart';

Color _parseCssColor(String css) {
  if (css.startsWith('rgba(')) {
    final vals = css.substring(5, css.length - 1).split(',');
    return Color.fromRGBO(
      int.parse(vals[0].trim()),
      int.parse(vals[1].trim()),
      int.parse(vals[2].trim()),
      double.parse(vals[3].trim()),
    );
  }
  if (css.startsWith('#')) {
    final h = css.substring(1);
    return Color(int.parse('FF${h.padLeft(6, '0')}', radix: 16));
  }
  return Colors.black87;
}

Color _overlayTextColor(Color bg) {
  final luminance = bg.computeLuminance();
  return luminance > 0.4 ? Colors.black87 : Colors.white;
}

class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(generationProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Generated Posts'),
        actions: [
          if (state.isStreaming)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Builder(builder: (context) {
        if (state.error != null) {
          return _ErrorView(
            error: state.error!,
            onRetry: () => ref.read(generationProvider.notifier).reset(),
          );
        }

        if (state.posts.isEmpty && state.isStreaming) {
          return const _StreamingPlaceholder();
        }

        if (state.posts.isEmpty) {
          return _ErrorView(
            error: 'No posts generated. Try modifying your prompt or tap Generate Fresh.',
            onRetry: () => ref.read(generationProvider.notifier).forceRegenerate(),
          );
        }

        return _PostsList(state: state, ref: ref);
      }),
    );
  }
}

class _PostsList extends StatelessWidget {
  final GenerationState state;
  final WidgetRef ref;

  const _PostsList({required this.state, required this.ref});

  @override
  Widget build(BuildContext context) {
    final sub = ref.read(subscriptionProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Streaming indicator
        if (state.isStreaming) ...[
          _StreamingBadge(),
          const SizedBox(height: 16),
        ],

        // Duplicate notice
        if (state.isDuplicate) ...[
          _DuplicateNotice(
            onForceRegenerate: () =>
                ref.read(generationProvider.notifier).forceRegenerate(),
          ),
          const SizedBox(height: 16),
        ],

        // Post cards with optional image section above each
        ...state.posts.map((post) {
          final selectedIndex =
              state.selectedVariationIndices[post.platform] ?? 0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Images section above this post's card
              if (state.images.isNotEmpty || (sub?.canUseAiImages == true))
                _ImageSection(
                  images: state.images,
                  initialIndex:
                      state.platformImageRecommendations[post.platform] ?? 0,
                  canGenerateAi: sub?.canUseAiImages ?? false,
                  aiImagesRemaining: sub?.aiImagesRemaining ?? 0,
                  platform: post.platform,
                ),
              PostCard(
                post: post,
                selectedVariationIndex: selectedIndex,
                onVariationChanged: (i) {
                  ref
                      .read(generationProvider.notifier)
                      .setVariationIndex(post.platform, i);
                },
                onSave: (variation) async {
                  final saved = await ref
                      .read(generationProvider.notifier)
                      .savePost(
                        platform: post.platform,
                        content: variation.content,
                        originalText: '',
                        principlesUsed: post.principlesUsed,
                        explanation: post.explanation,
                        hashtags: variation.hashtags,
                        toneUsed: post.toneUsed,
                      );
                  if (saved != null && context.mounted) {
                    showSuccessSnackbar(context, 'Post saved to My Posts!');
                    ref
                        .read(postsProvider.notifier)
                        .loadPosts(refresh: true);
                  }
                },
              ),
            ],
          );
        }),

        // Analysis section
        if (!state.isStreaming && state.analysis.isNotEmpty) ...[
          const SizedBox(height: 8),
          _AnalysisSection(analysis: state.analysis),
        ],

        const SizedBox(height: 24),
      ],
    );
  }
}

// ─── Image Section ────────────────────────────────────────────────────────

class _ImageSection extends ConsumerStatefulWidget {
  final List<UnifiedImage> images;
  final int initialIndex;
  final bool canGenerateAi;
  final int aiImagesRemaining;
  final String platform;

  const _ImageSection({
    required this.images,
    required this.initialIndex,
    required this.canGenerateAi,
    required this.aiImagesRemaining,
    required this.platform,
  });

  @override
  ConsumerState<_ImageSection> createState() => _ImageSectionState();
}

class _ImageSectionState extends ConsumerState<_ImageSection> {
  late int _currentIndex;
  final _repaintKey = GlobalKey();
  final int _maxEditsAllowed = 3;
  String _imageStylePref = 'graphic';

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.images.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.images.length - 1);
  }

  void _prev() {
    if (_currentIndex > 0) setState(() => _currentIndex--);
  }

  void _next() {
    if (_currentIndex < widget.images.length - 1) {
      setState(() => _currentIndex++);
    }
  }

  Widget _buildAiLoading() {
    return const Card(
      margin: EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Generating AI image…',
                style: TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildAiError(String error) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 36),
            const SizedBox(height: 8),
            Text(error,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => ref
                  .read(generationProvider.notifier)
                  .setAIGeneratedImage(widget.platform, null),
              child: const Text('Dismiss'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGenerateAiButton() {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.image_outlined, size: 48, color: Colors.grey),
            const SizedBox(height: 8),
            if (widget.aiImagesRemaining > 0) ...[
              Text(
                '${widget.aiImagesRemaining} AI image(s) remaining',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
            ],
            ElevatedButton.icon(
              onPressed: () => _showGenerateAiDialog(),
              icon: const Icon(Icons.auto_awesome, size: 16),
              label: const Text('Generate AI Image'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAiImageCard(AIGeneratedImage aiImage) {
    final imageBytes = base64Decode(aiImage.imageBase64!);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          RepaintBoundary(
            key: _repaintKey,
            child: AspectRatio(
              aspectRatio: 1,
              child: Stack(fit: StackFit.expand, children: [
                Image.memory(imageBytes, fit: BoxFit.cover),
                if (aiImage.textOverlay != null)
                  _TextOverlayWidget(
                    overlay: aiImage.textOverlay!,
                    onUpdate: (o) => ref
                        .read(generationProvider.notifier)
                        .setTextOverlay(widget.platform, o),
                    onDismiss: () => ref
                        .read(generationProvider.notifier)
                        .setTextOverlay(widget.platform, null),
                  ),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (aiImage.textOverlay != null) ...[
                  _FontSizeRow(
                    overlay: aiImage.textOverlay!,
                    platform: widget.platform,
                    ref: ref,
                  ),
                  const SizedBox(height: 8),
                  _ColorRow(
                    overlay: aiImage.textOverlay!,
                    platform: widget.platform,
                  ),
                  const SizedBox(height: 8),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (aiImage.textOverlay == null)
                      TextButton.icon(
                        onPressed: () => ref
                            .read(generationProvider.notifier)
                            .setTextOverlay(
                              widget.platform,
                              const TextOverlay(
                                  text: 'Your text here',
                                  x: 50,
                                  y: 10,
                                  fontSize: 16),
                            ),
                        icon: const Icon(Icons.text_fields, size: 16),
                        label: const Text('Add Text',
                            style: TextStyle(fontSize: 12)),
                      ),
                    const SizedBox(width: 8),
                    if (aiImage.editCount < _maxEditsAllowed)
                      TextButton.icon(
                        onPressed: () => _showEditDialog(aiImage),
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Edit',
                            style: TextStyle(fontSize: 12)),
                      ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: _shareComposited,
                      icon: const Icon(Icons.share, size: 16),
                      label: const Text('Share',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
                Text(
                  '${_maxEditsAllowed - aiImage.editCount} edit(s) remaining',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface
                        .withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showGenerateAiDialog() {
    String stylePref = _imageStylePref;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Generate AI Image'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'An image will be automatically generated based on your post content.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Text('Style',
                  style: Theme.of(ctx).textTheme.bodySmall),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final pair in [
                    ('Photo', 'photo'),
                    ('Graphic', 'graphic'),
                  ])
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(pair.$1),
                        selected: stylePref == pair.$2,
                        onSelected: (_) => setDialogState(
                            () => stylePref = pair.$2),
                      ),
                    ),
                ],
              ),
              if (widget.aiImagesRemaining > 0) ...[
                const SizedBox(height: 8),
                Text(
                  '${widget.aiImagesRemaining} AI image(s) remaining',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _imageStylePref = stylePref);
                // Auto-generate using post content — no manual description needed
                final genState = ref.read(generationProvider);
                final post = genState.posts
                    .where((p) => p.platform == widget.platform)
                    .firstOrNull;
                final prompt = post != null && post.variations.isNotEmpty
                    ? post.variations.first.content
                    : 'Generate an image';
                ref
                    .read(generationProvider.notifier)
                    .generateAIImageForPlatform(
                      widget.platform,
                      prompt,
                      stylePreference: stylePref,
                    );
              },
              child: const Text('Generate'),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditDialog(AIGeneratedImage aiImage) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit AI Image'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ctrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Edit instruction',
                hintText: 'Make the background darker…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_maxEditsAllowed - aiImage.editCount} edit(s) remaining',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final instruction = ctrl.text.trim();
              if (instruction.isEmpty) return;
              Navigator.pop(ctx);
              ref
                  .read(generationProvider.notifier)
                  .editAIImageForPlatform(
                    widget.platform,
                    instruction,
                    _maxEditsAllowed,
                  );
            },
            child: const Text('Apply Edit'),
          ),
        ],
      ),
    );
  }

  Future<void> _shareComposited() async {
    try {
      final boundary = _repaintKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(bytes,
                mimeType: 'image/png', name: 'ai_image.png')
          ],
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Share failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final genState = ref.watch(generationProvider);
    final aiImage = genState.aiGeneratedImages[widget.platform];
    final isLoading =
        genState.aiImageLoading[widget.platform] ?? false;
    final aiError = genState.aiImageError[widget.platform];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // AI image section
        if (isLoading)
          _buildAiLoading()
        else if (aiError != null)
          _buildAiError(aiError)
        else if (aiImage != null &&
            aiImage.success &&
            aiImage.imageBase64 != null)
          _buildAiImageCard(aiImage)
        else if (widget.canGenerateAi)
          _buildGenerateAiButton(),

        // Stock carousel (if images exist)
        if (widget.images.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    widget.images[_currentIndex].url,
                    fit: BoxFit.cover,
                    loadingBuilder: (ctx, child, progress) {
                      if (progress == null) return child;
                      return Container(
                        color: theme.colorScheme.surface,
                        child: const Center(
                            child: CircularProgressIndicator()),
                      );
                    },
                    errorBuilder: (ctx, _, __) => Container(
                      color: theme.colorScheme.surface,
                      child: Icon(Icons.broken_image_outlined,
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.3),
                          size: 48),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 8),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.chevron_left),
                            onPressed:
                                _currentIndex > 0 ? _prev : null,
                            iconSize: 20,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                                minWidth: 32, minHeight: 32),
                          ),
                          Text(
                            '${_currentIndex + 1} / ${widget.images.length}',
                            style: theme.textTheme.bodySmall,
                          ),
                          IconButton(
                            icon: const Icon(Icons.chevron_right),
                            onPressed: _currentIndex <
                                    widget.images.length - 1
                                ? _next
                                : null,
                            iconSize: 20,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                                minWidth: 32, minHeight: 32),
                          ),
                        ],
                      ),
                      if (widget.images[_currentIndex].photographer
                              .isNotEmpty &&
                          widget.images[_currentIndex].source !=
                              'ai') ...[
                        Text(
                          'Photo by ${widget.images[_currentIndex].photographer}',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.5)),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 4),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton.icon(
                            onPressed: () {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(const SnackBar(
                                content: Text('Image URL copied'),
                                duration: Duration(seconds: 1),
                              ));
                            },
                            icon: const Icon(Icons.link, size: 16),
                            label: const Text('Copy URL',
                                style: TextStyle(fontSize: 12)),
                            style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ─── Text Overlay Widget ──────────────────────────────────────────────────

class _TextOverlayWidget extends StatefulWidget {
  final TextOverlay overlay;
  final void Function(TextOverlay) onUpdate;
  final VoidCallback onDismiss;

  const _TextOverlayWidget({
    required this.overlay,
    required this.onUpdate,
    required this.onDismiss,
  });

  @override
  State<_TextOverlayWidget> createState() => _TextOverlayWidgetState();
}

class _TextOverlayWidgetState extends State<_TextOverlayWidget> {
  late double _x;
  late double _y;

  @override
  void initState() {
    super.initState();
    _x = widget.overlay.x;
    _y = widget.overlay.y;
  }

  @override
  void didUpdateWidget(_TextOverlayWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.overlay.x != widget.overlay.x) _x = widget.overlay.x;
    if (oldWidget.overlay.y != widget.overlay.y) _y = widget.overlay.y;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (ctx, constraints) {
      final w = constraints.maxWidth;
      final h = constraints.maxHeight;
      final xPx = (_x / 100) * w;
      final yPx = (_y / 100) * h;
      final bgColor =
          _parseCssColor(widget.overlay.bgColor ?? 'rgba(0,0,0,0.65)');
      return Stack(children: [
        Positioned(
          left: (xPx - 60).clamp(0.0, w - 120),
          top: yPx.clamp(0.0, h - 40),
          child: GestureDetector(
            onPanUpdate: (d) {
              setState(() {
                _x = ((_x / 100 * w + d.delta.dx) / w * 100)
                    .clamp(5.0, 95.0);
                _y = ((_y / 100 * h + d.delta.dy) / h * 100)
                    .clamp(5.0, 90.0);
              });
              widget.onUpdate(widget.overlay.copyWith(x: _x, y: _y));
            },
            onTap: () => _editText(context),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 200),
              padding: const EdgeInsets.symmetric(
                  horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.overlay.text,
                style: TextStyle(
                  color: _overlayTextColor(bgColor),
                  fontSize: widget.overlay.fontSize ?? 16,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 8,
          top: 8,
          child: GestureDetector(
            onTap: widget.onDismiss,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(4),
              child: const Icon(Icons.close,
                  color: Colors.white, size: 14),
            ),
          ),
        ),
      ]);
    });
  }

  void _editText(BuildContext context) {
    final ctrl = TextEditingController(text: widget.overlay.text);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Edit text'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration:
              const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.onUpdate(
                  widget.overlay.copyWith(text: ctrl.text));
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// ─── Font Size Row ────────────────────────────────────────────────────────

class _FontSizeRow extends StatelessWidget {
  final TextOverlay overlay;
  final String platform;
  final WidgetRef ref;

  const _FontSizeRow({
    required this.overlay,
    required this.platform,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    const sizes = [
      ('S', 13.0),
      ('M', 16.0),
      ('L', 20.0),
      ('XL', 26.0),
    ];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final pair in sizes)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: OutlinedButton(
              onPressed: () => ref
                  .read(generationProvider.notifier)
                  .setTextOverlay(
                      platform, overlay.copyWith(fontSize: pair.$2)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(36, 32),
                padding: EdgeInsets.zero,
                side: BorderSide(
                  color: (overlay.fontSize ?? 16) == pair.$2
                      ? Theme.of(context).colorScheme.primary
                      : Colors.grey,
                  width: (overlay.fontSize ?? 16) == pair.$2 ? 2 : 1,
                ),
              ),
              child: Text(pair.$1,
                  style: const TextStyle(fontSize: 12)),
            ),
          ),
      ],
    );
  }
}

// ─── Color Row ────────────────────────────────────────────────────────────

class _ColorRow extends ConsumerWidget {
  final TextOverlay overlay;
  final String platform;

  const _ColorRow({
    required this.overlay,
    required this.platform,
  });

  static const _defaults = [
    'rgba(0,0,0,0.7)',
    'rgba(255,255,255,0.85)',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brandColors =
        ref.watch(activeWorkspaceProvider)?.brandColors ?? [];
    final allColors = [..._defaults, ...brandColors.take(5)];
    final current = overlay.bgColor ?? _defaults[0];
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (final css in allColors)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: GestureDetector(
              onTap: () => ref
                  .read(generationProvider.notifier)
                  .setTextOverlay(
                      platform, overlay.copyWith(bgColor: css)),
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _parseCssColor(css),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: css == current
                        ? Theme.of(context).colorScheme.primary
                        : Colors.grey,
                    width: css == current ? 2.5 : 1,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ─── Other widgets ────────────────────────────────────────────────────────

class _StreamingBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: kPrimaryColor,
          ),
        ),
        SizedBox(width: 8),
        Text(
          'Generating posts...',
          style: TextStyle(
            fontSize: 13,
            color: kPrimaryColor,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _DuplicateNotice extends ConsumerWidget {
  final VoidCallback? onForceRegenerate;

  const _DuplicateNotice({this.onForceRegenerate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kWarningColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: kWarningColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.cached, color: kWarningColor, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Similar prompt detected — showing cached results.',
                  style: TextStyle(
                    fontSize: 13,
                    color: kWarningColor,
                  ),
                ),
                if (onForceRegenerate != null) ...[
                  const SizedBox(height: 4),
                  TextButton(
                    onPressed: onForceRegenerate,
                    style: TextButton.styleFrom(
                      foregroundColor: kWarningColor,
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 28),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    child: const Text('Force Regenerate'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnalysisSection extends StatefulWidget {
  final Map<String, String> analysis;

  const _AnalysisSection({required this.analysis});

  @override
  State<_AnalysisSection> createState() => _AnalysisSectionState();
}

class _AnalysisSectionState extends State<_AnalysisSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Row(
                children: [
                  const Icon(Icons.psychology_outlined, size: 18),
                  const SizedBox(width: 8),
                  Text('Psychology Analysis',
                      style: theme.textTheme.titleMedium),
                  const Spacer(),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                  ),
                ],
              ),
            ),
            if (_expanded) ...[
              const SizedBox(height: 12),
              ...widget.analysis.entries.map((entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.key,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          entry.value,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}

class _StreamingPlaceholder extends StatelessWidget {
  const _StreamingPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 24),
          Text(
            'ZUPA is crafting your posts...',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 8),
          Text(
            'Applying psychological principles',
            style: TextStyle(fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline,
                color: Theme.of(context).colorScheme.error, size: 48),
            const SizedBox(height: 16),
            Text('Generation Failed',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }
}
