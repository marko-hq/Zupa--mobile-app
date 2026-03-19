import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../models/generate.dart';
import '../../providers/posts_provider.dart';
import '../../providers/preferences_provider.dart';
import '../../providers/prompt_provider.dart';
import '../../providers/workspace_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common/zupa_button.dart';
import '../../widgets/common/zupa_text_field.dart';
import '../../widgets/common/error_snackbar.dart';
import '../../widgets/generate/platform_selector.dart';
import '../../widgets/generate/tone_selector.dart';
import '../../widgets/generate/persona_selector.dart';
import '../../widgets/generate/content_ideas.dart';

class GenerateScreen extends ConsumerStatefulWidget {
  const GenerateScreen({super.key});

  @override
  ConsumerState<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends ConsumerState<GenerateScreen> {
  final _promptCtrl = TextEditingController();
  List<String> _selectedPlatforms = ['instagram'];
  String? _selectedTone;
  List<String> _selectedPersonaIds = [];
  String? _selectedServiceId;
  String _imageMode = ImageMode.none;
  String _imageStylePref = 'graphic'; // 'photo' | 'graphic'
  bool _perPlatformTones = false;
  final Map<String, String?> _platformToneMap = {};
  List<Map<String, dynamic>> _tones = [];
  bool _loadingTones = false;
  bool _prefsLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadTones();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ws = ref.read(workspaceProvider);
      if (ws.workspaces.isEmpty) {
        ref.read(workspaceProvider.notifier).loadWorkspaces();
        ref.read(workspaceProvider.notifier).loadSubscription();
      }
      // Load prompts for the sheet
      final promptState = ref.read(promptProvider);
      if (promptState.prompts.isEmpty) {
        ref.read(promptProvider.notifier).loadPrompts();
      }
      // Initialize from preferences
      _initFromPreferences();
    });
  }

  void _initFromPreferences() {
    if (_prefsLoaded) return;
    final prefs = ref.read(preferencesProvider).preferences;
    if (prefs != null) {
      setState(() {
        if (prefs.defaultPlatforms.isNotEmpty) {
          _selectedPlatforms = List.from(prefs.defaultPlatforms);
        }
        if (prefs.defaultTone != null) {
          _selectedTone = prefs.defaultTone;
        }
        _prefsLoaded = true;
      });
    }
  }

  Future<void> _loadTones() async {
    setState(() => _loadingTones = true);
    try {
      final tones = await ApiService().getTones();
      if (mounted) setState(() => _tones = tones);
    } catch (_) {}
    if (mounted) setState(() => _loadingTones = false);
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    super.dispose();
  }

  int get _maxPlatforms {
    final sub = ref.read(subscriptionProvider);
    return sub?.platformsPerGeneration ?? 1;
  }

  Future<void> _generate() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) {
      showErrorSnackbar(context, 'Please enter a prompt');
      return;
    }
    if (_selectedPlatforms.isEmpty) {
      showErrorSnackbar(context, 'Please select at least one platform');
      return;
    }

    List<PlatformTone>? platformTones;
    if (_perPlatformTones) {
      platformTones = _selectedPlatforms
          .where((p) => _platformToneMap[p] != null)
          .map((p) => PlatformTone(platform: p, tone: _platformToneMap[p]!))
          .toList();
      if (platformTones.isEmpty) platformTones = null;
    } else if (_selectedTone != null) {
      platformTones = _selectedPlatforms
          .map((p) => PlatformTone(platform: p, tone: _selectedTone!))
          .toList();
    }

    final request = GenerateRequest(
      text: prompt,
      platforms: _selectedPlatforms,
      platformTones: platformTones,
      imageMode: _imageMode,
      serviceId: _selectedServiceId,
      personaIds:
          _selectedPersonaIds.isNotEmpty ? _selectedPersonaIds : null,
      imageStylePreference:
          _imageMode == ImageMode.aiGenerate ? _imageStylePref : null,
    );

    if (mounted) context.push('/generate/result');
    await ref.read(generationProvider.notifier).generate(request);
  }

  Future<void> _savePrompt() async {
    final prompt = _promptCtrl.text.trim();
    if (prompt.isEmpty) return;
    final saved =
        await ref.read(promptProvider.notifier).savePrompt(prompt);
    if (mounted) {
      if (saved) {
        showSuccessSnackbar(context, 'Prompt saved');
      } else {
        showErrorSnackbar(context, 'Could not save prompt');
      }
    }
  }

  void _showSavedPromptsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _SavedPromptsSheet(
        onSelect: (text) {
          setState(() => _promptCtrl.text = text);
          Navigator.pop(ctx);
        },
        onDelete: (id) {
          ref.read(promptProvider.notifier).deletePrompt(id);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sub = ref.watch(subscriptionProvider);
    final personas = ref.watch(workspacePersonasProvider);
    final services = ref.watch(workspaceServicesProvider);
    final isGenerating = ref.watch(generationProvider).isStreaming;
    final promptState = ref.watch(promptProvider);

    // Init prefs once they load — use ref.listen so it fires at most once
    // per provider change, between frames, not mid-paint via addPostFrameCallback.
    ref.listen(preferencesProvider, (_, __) {
      if (!_prefsLoaded) _initFromPreferences();
    });

    return Scaffold(
      appBar: AppBar(
        title: const Text('Generate'),
        actions: [
          if (sub != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${sub.generationsRemaining}/${sub.generationLimit} left',
                    style: TextStyle(
                      fontSize: 12,
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Content Ideas carousel
              ContentIdeasWidget(
                onInsertPrompt: (text) {
                  setState(() => _promptCtrl.text = text);
                },
              ),

              // Prompt input
              ZupaTextField(
                label: 'What do you want to post about?',
                hint:
                    'e.g. "Announce our new product launch with excitement and urgency"',
                controller: _promptCtrl,
                maxLines: 4,
                maxLength: 1000,
              ),

              // Prompt actions row
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _showSavedPromptsSheet,
                    icon: const Icon(Icons.bookmarks_outlined, size: 16),
                    label: const Text('My Prompts'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      textStyle: const TextStyle(fontSize: 13),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _promptCtrl,
                    builder: (ctx, val, _) {
                      if (val.text.trim().isEmpty ||
                          !promptState.canSaveMore) {
                        return const SizedBox.shrink();
                      }
                      return IconButton(
                        tooltip: 'Save prompt',
                        icon: const Icon(Icons.bookmark_add_outlined,
                            size: 20),
                        onPressed: _savePrompt,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                            minWidth: 36, minHeight: 36),
                      );
                    },
                  ),
                ],
              ),

              const SizedBox(height: 20),

              // Platform selector
              PlatformSelector(
                selected: _selectedPlatforms,
                maxSelectable: _maxPlatforms,
                onToggle: (platform, isSelected) {
                  setState(() {
                    if (isSelected) {
                      if (_selectedPlatforms.length < _maxPlatforms) {
                        _selectedPlatforms = [
                          ..._selectedPlatforms,
                          platform
                        ];
                      }
                    } else {
                      _selectedPlatforms = _selectedPlatforms
                          .where((p) => p != platform)
                          .toList();
                      _platformToneMap.remove(platform);
                    }
                  });
                },
              ),

              // Service selector
              if (services.isNotEmpty &&
                  sub?.canUseServiceSpecificPosts == true) ...[
                const SizedBox(height: 20),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedServiceId,
                  decoration: const InputDecoration(
                    labelText: 'Service',
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                        value: null, child: Text('No service filter')),
                    ...services.map((s) => DropdownMenuItem<String?>(
                          value: s.id,
                          child: Text(s.name),
                        )),
                  ],
                  onChanged: (v) =>
                      setState(() => _selectedServiceId = v),
                ),
              ],

              // Image mode chips
              if (sub != null) ...[
                const SizedBox(height: 20),
                Text('Images',
                    style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.7))),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _ImageModeChip(
                        label: 'No Images',
                        value: ImageMode.none,
                        selected: _imageMode,
                        onTap: () =>
                            setState(() => _imageMode = ImageMode.none),
                      ),
                      const SizedBox(width: 8),
                      _ImageModeChip(
                        label: 'Stock Photos',
                        value: ImageMode.stock,
                        selected: _imageMode,
                        onTap: () =>
                            setState(() => _imageMode = ImageMode.stock),
                      ),
                      const SizedBox(width: 8),
                      _ImageModeChip(
                        label: 'AI Generate',
                        value: ImageMode.aiGenerate,
                        selected: _imageMode,
                        disabled: sub.canUseAiImages != true,
                        tooltip: sub.canUseAiImages != true
                            ? 'Upgrade to use AI images'
                            : null,
                        onTap: sub.canUseAiImages
                            ? () => setState(
                                () => _imageMode = ImageMode.aiGenerate)
                            : null,
                      ),
                    ],
                  ),
                ),
                if (_imageMode == ImageMode.aiGenerate) ...[
                  const SizedBox(height: 8),
                  Text('Image style',
                      style: theme.textTheme.bodySmall),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      for (final pair in [
                        ('Photo', 'photo'),
                        ('Graphic', 'graphic'),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _ImageModeChip(
                            label: pair.$1,
                            value: pair.$2,
                            selected: _imageStylePref,
                            onTap: () =>
                                setState(() => _imageStylePref = pair.$2),
                          ),
                        ),
                    ],
                  ),
                ],
              ],

              const SizedBox(height: 20),

              // Tone selector (global or per-platform)
              if (!_loadingTones) ...[
                Row(
                  children: [
                    Expanded(
                      child: _perPlatformTones
                          ? Text('Tones per Platform',
                              style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.7)))
                          : ToneSelector(
                              selectedTone: _selectedTone,
                              tones: _tones,
                              onChanged: (tone) =>
                                  setState(() => _selectedTone = tone),
                            ),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _perPlatformTones = !_perPlatformTones),
                      child: Text(_perPlatformTones
                          ? 'Global tone'
                          : 'Per platform'),
                    ),
                  ],
                ),
                if (_perPlatformTones) ...[
                  const SizedBox(height: 8),
                  ..._selectedPlatforms.map((platform) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 90,
                              child: Text(
                                _capitalize(platform),
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            Expanded(
                              child: ToneSelector(
                                selectedTone: _platformToneMap[platform],
                                tones: _tones,
                                onChanged: (tone) => setState(() =>
                                    _platformToneMap[platform] = tone),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],
              ],

              // Persona selector
              if (personas.isNotEmpty) ...[
                const SizedBox(height: 20),
                PersonaSelector(
                  personas: personas,
                  selectedIds: _selectedPersonaIds,
                  onChanged: (ids) =>
                      setState(() => _selectedPersonaIds = ids),
                ),
              ],

              const SizedBox(height: 24),

              // Generate button
              ZupaButton(
                label: isGenerating ? 'Generating...' : 'Generate Posts',
                isLoading: isGenerating,
                onPressed: isGenerating ? null : _generate,
                leadingIcon: isGenerating
                    ? null
                    : const Icon(Icons.auto_awesome,
                        size: 18, color: Colors.white),
              ),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

// ─── Image Mode Chip ──────────────────────────────────────────────────────

class _ImageModeChip extends StatelessWidget {
  final String label;
  final String value;
  final String selected;
  final VoidCallback? onTap;
  final bool disabled;
  final String? tooltip;

  const _ImageModeChip({
    required this.label,
    required this.value,
    required this.selected,
    this.onTap,
    this.disabled = false,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSelected = selected == value;
    final chip = GestureDetector(
      onTap: disabled ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.colorScheme.primary
              : theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline.withValues(alpha: 0.4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight:
                isSelected ? FontWeight.w600 : FontWeight.normal,
            color: disabled
                ? theme.colorScheme.onSurface.withValues(alpha: 0.35)
                : isSelected
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );

    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: chip);
    }
    return chip;
  }
}

// ─── Saved Prompts Sheet ──────────────────────────────────────────────────

class _SavedPromptsSheet extends ConsumerWidget {
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onDelete;

  const _SavedPromptsSheet(
      {required this.onSelect, required this.onDelete});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final promptState = ref.watch(promptProvider);
    final theme = Theme.of(context);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      maxChildSize: 0.85,
      builder: (ctx, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Text('Saved Prompts', style: theme.textTheme.titleMedium),
                const Spacer(),
                IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: promptState.isLoading
                ? const Center(child: CircularProgressIndicator())
                : promptState.prompts.isEmpty
                    ? Center(
                        child: Text('No saved prompts',
                            style: theme.textTheme.bodyMedium))
                    : ListView.builder(
                        controller: scrollCtrl,
                        itemCount: promptState.prompts.length,
                        itemBuilder: (ctx, i) {
                          final prompt = promptState.prompts[i];
                          return Dismissible(
                            key: Key(prompt.id),
                            direction:
                                DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 16),
                              color: theme.colorScheme.error,
                              child: const Icon(Icons.delete,
                                  color: Colors.white),
                            ),
                            onDismissed: (_) => onDelete(prompt.id),
                            child: ListTile(
                              title: Text(
                                prompt.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                prompt.promptText,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                              onTap: () => onSelect(prompt.promptText),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
