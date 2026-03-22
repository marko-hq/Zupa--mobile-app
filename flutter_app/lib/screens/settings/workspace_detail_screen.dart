import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants.dart';
import '../../models/workspace.dart';
import '../../providers/workspace_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common/zupa_button.dart';
import '../../widgets/common/zupa_text_field.dart';
import '../../widgets/common/error_snackbar.dart';

class WorkspaceDetailScreen extends ConsumerStatefulWidget {
  final String workspaceId;

  const WorkspaceDetailScreen({super.key, required this.workspaceId});

  @override
  ConsumerState<WorkspaceDetailScreen> createState() =>
      _WorkspaceDetailScreenState();
}

class _WorkspaceDetailScreenState
    extends ConsumerState<WorkspaceDetailScreen> {
  final _nameCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _audienceCtrl = TextEditingController();
  final _brandVoiceCtrl = TextEditingController();
  // Visual Brand DNA
  final _brandColorsCtrl = TextEditingController();
  final _visualStyleCtrl = TextEditingController();
  final _visualMoodCtrl = TextEditingController();
  final _photographyStyleCtrl = TextEditingController();
  final _logoDescCtrl = TextEditingController();

  bool _isLoading = false;
  bool _isResearching = false;
  bool _isUploadingLogo = false;
  Workspace? _workspace;
  List<WorkspaceService> _services = [];
  Uint8List? _localLogoBytes; // For preview before upload
  String? _extractedLogoUrl; // Logo auto-detected from website

  @override
  void initState() {
    super.initState();
    _urlCtrl.addListener(() => setState(() {}));
    _loadWorkspace();
  }

  Future<void> _loadWorkspace() async {
    setState(() => _isLoading = true);
    try {
      final data = await ApiService().getWorkspace(widget.workspaceId);
      final ws =
          Workspace.fromJson(data['workspace'] as Map<String, dynamic>);
      final services = (data['services'] as List<dynamic>?)
              ?.map(
                  (e) => WorkspaceService.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [];

      _populateControllers(ws);
      _workspace = ws;
      _services = services;
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _populateControllers(Workspace ws) {
    _nameCtrl.text = ws.name;
    _urlCtrl.text = ws.companyUrl ?? '';
    _industryCtrl.text = ws.industry ?? '';
    _descCtrl.text = ws.description ?? '';
    _audienceCtrl.text = ws.targetAudience ?? '';
    _brandVoiceCtrl.text = ws.brandVoice ?? '';
    _brandColorsCtrl.text = ws.brandColors.join(', ');
    _visualStyleCtrl.text = ws.visualStyle ?? '';
    _visualMoodCtrl.text = ws.visualMood ?? '';
    _photographyStyleCtrl.text = ws.photographyStyle ?? '';
    _logoDescCtrl.text = ws.logoDescription ?? '';
  }

  Future<void> _save() async {
    setState(() => _isLoading = true);
    try {
      final brandColors = _brandColorsCtrl.text.trim().isNotEmpty
          ? _brandColorsCtrl.text
              .split(',')
              .map((c) => c.trim())
              .where((c) => c.isNotEmpty)
              .toList()
          : <String>[];

      await ref.read(workspaceProvider.notifier).updateWorkspace(
        widget.workspaceId,
        {
          'name': _nameCtrl.text.trim(),
          if (_urlCtrl.text.trim().isNotEmpty)
            'company_url': _urlCtrl.text.trim(),
          if (_industryCtrl.text.trim().isNotEmpty)
            'industry': _industryCtrl.text.trim(),
          if (_descCtrl.text.trim().isNotEmpty)
            'description': _descCtrl.text.trim(),
          if (_audienceCtrl.text.trim().isNotEmpty)
            'target_audience': _audienceCtrl.text.trim(),
          if (_brandVoiceCtrl.text.trim().isNotEmpty)
            'brand_voice': _brandVoiceCtrl.text.trim(),
          if (brandColors.isNotEmpty) 'brand_colors': brandColors,
          if (_visualStyleCtrl.text.trim().isNotEmpty)
            'visual_style': _visualStyleCtrl.text.trim(),
          if (_visualMoodCtrl.text.trim().isNotEmpty)
            'visual_mood': _visualMoodCtrl.text.trim(),
          if (_photographyStyleCtrl.text.trim().isNotEmpty)
            'photography_style': _photographyStyleCtrl.text.trim(),
          if (_logoDescCtrl.text.trim().isNotEmpty)
            'logo_description': _logoDescCtrl.text.trim(),
        },
      );
      if (mounted) showSuccessSnackbar(context, 'Workspace updated');
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _analyseCompany() async {
    var url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      showErrorSnackbar(context, 'Please enter a website URL first');
      return;
    }
    // Normalize URL — add https:// if missing
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'https://$url';
      _urlCtrl.text = url;
    }
    setState(() => _isResearching = true);
    try {
      // Save the URL to the workspace first
      await ApiService().updateWorkspace(widget.workspaceId, {
        'company_url': url,
      });
      // Then run the analysis
      final result = await ApiService().researchCompany(widget.workspaceId, url);

      // Save the researched profile fields back to the workspace
      final updateData = <String, dynamic>{};
      if (result['company_name'] != null) {
        updateData['name'] = result['company_name'];
      }
      if (result['industry'] != null) {
        updateData['industry'] = result['industry'];
      }
      if (result['description'] != null) {
        updateData['description'] = result['description'];
      }
      if (result['target_audience'] != null) {
        updateData['target_audience'] = result['target_audience'];
      }
      if (result['brand_voice'] != null) {
        updateData['brand_voice'] = result['brand_voice'];
      }

      // Visual Brand DNA fields from research
      final brandColors = result['brand_colors'] as List<dynamic>?;
      if (brandColors != null && brandColors.isNotEmpty) {
        updateData['brand_colors'] = brandColors.cast<String>();
        updateData['primary_color'] = brandColors.first;
      }
      if (result['visual_style'] != null) {
        updateData['visual_style'] = result['visual_style'];
      }
      if (result['visual_mood'] != null) {
        updateData['visual_mood'] = result['visual_mood'];
      }
      if (result['photography_style'] != null) {
        updateData['photography_style'] = result['photography_style'];
      }
      if (result['logo_description'] != null) {
        updateData['logo_description'] = result['logo_description'];
      }

      if (updateData.isNotEmpty) {
        await ApiService().updateWorkspace(widget.workspaceId, updateData);
      }

      // Store extracted logo for user preview
      final extractedLogo = result['extracted_logo_url'] as String?;
      if (extractedLogo != null && extractedLogo.isNotEmpty) {
        _extractedLogoUrl = extractedLogo;
      }

      // Create suggested services from research
      final suggestedServices = result['suggested_services'] as List<dynamic>?;
      if (suggestedServices != null && suggestedServices.isNotEmpty) {
        for (final svc in suggestedServices) {
          if (svc is Map<String, dynamic>) {
            try {
              await ApiService().createService(widget.workspaceId, {
                'name': svc['name'] ?? '',
                if (svc['description'] != null)
                  'description': svc['description'],
              });
            } catch (_) {} // Skip duplicates
          }
        }
      }

      // Reload workspace to get all the analysed data
      await _loadWorkspace();
      // Reload services
      try {
        final services =
            await ApiService().getWorkspaceServices(widget.workspaceId);
        setState(() => _services = services);
      } catch (_) {}

      // Auto-generate personas
      try {
        await ref
            .read(workspaceProvider.notifier)
            .generatePersonas(widget.workspaceId);
      } catch (_) {} // Non-critical

      if (mounted) {
        showSuccessSnackbar(context, 'Company analysed successfully');
      }
    } catch (e) {
      if (mounted) {
        showErrorSnackbar(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _isResearching = false);
    }
  }

  Future<void> _activate() async {
    await ref
        .read(workspaceProvider.notifier)
        .activateWorkspace(widget.workspaceId);
    if (mounted) showSuccessSnackbar(context, 'Workspace activated');
  }

  Future<void> _pickAndUploadLogo() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    setState(() {
      _localLogoBytes = bytes;
      _isUploadingLogo = true;
    });

    try {
      await ref.read(workspaceProvider.notifier).uploadLogo(
            widget.workspaceId,
            bytes,
            picked.name,
          );
      // Reload workspace to get the new logo URL
      await _loadWorkspace();
      if (mounted) showSuccessSnackbar(context, 'Logo uploaded');
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingLogo = false;
          _localLogoBytes = null;
        });
      }
    }
  }

  Future<void> _deleteLogo() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Logo'),
        content: const Text('Are you sure you want to remove the workspace logo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove', style: TextStyle(color: kErrorColor)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(workspaceProvider.notifier)
          .deleteLogo(widget.workspaceId);
      await _loadWorkspace();
      if (mounted) showSuccessSnackbar(context, 'Logo removed');
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    }
  }

  void _showAddServiceSheet() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Service',
                  style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Service Name *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isSaving
                      ? null
                      : () async {
                          if (nameCtrl.text.trim().isEmpty) return;
                          setSheetState(() => isSaving = true);
                          try {
                            final svc =
                                await ApiService().createService(
                              widget.workspaceId,
                              {
                                'name': nameCtrl.text.trim(),
                                if (descCtrl.text.trim().isNotEmpty)
                                  'description': descCtrl.text.trim(),
                              },
                            );
                            setState(() => _services.add(svc));
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted) {
                              showSuccessSnackbar(context, 'Service added');
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(content: Text(e.toString())));
                            }
                          }
                          setSheetState(() => isSaving = false);
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Add Service'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _deleteService(WorkspaceService service) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Service'),
        content:
            Text('Delete "${service.name}"? This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ref
          .read(workspaceProvider.notifier)
          .deleteService(widget.workspaceId, service.id);
      setState(() => _services.removeWhere((s) => s.id == service.id));
      if (mounted) showSuccessSnackbar(context, 'Service deleted');
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    _industryCtrl.dispose();
    _descCtrl.dispose();
    _audienceCtrl.dispose();
    _brandVoiceCtrl.dispose();
    _brandColorsCtrl.dispose();
    _visualStyleCtrl.dispose();
    _visualMoodCtrl.dispose();
    _photographyStyleCtrl.dispose();
    _logoDescCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workspaceProvider);
    final isActive = state.activeWorkspace?.id == widget.workspaceId;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_workspace?.name ?? 'Workspace'),
        actions: [
          if (!isActive)
            TextButton(
              onPressed: _activate,
              child: const Text('Set Active'),
            ),
        ],
      ),
      body: _isLoading && _workspace == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Active badge
                  if (isActive) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: kSuccessColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: kSuccessColor.withValues(alpha: 0.3)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle,
                              color: kSuccessColor, size: 16),
                          SizedBox(width: 6),
                          Text(
                            'Active Workspace',
                            style: TextStyle(
                              color: kSuccessColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // ── Logo Section ────────────────────────────────
                  Center(
                    child: Column(
                      children: [
                        GestureDetector(
                          onTap: _isUploadingLogo ? null : _pickAndUploadLogo,
                          child: Stack(
                            children: [
                              CircleAvatar(
                                radius: 44,
                                backgroundColor: kBorderDark,
                                backgroundImage: _localLogoBytes != null
                                    ? MemoryImage(_localLogoBytes!)
                                    : (_workspace?.logoUrl != null
                                        ? NetworkImage(_workspace!.logoUrl!)
                                        : null),
                                child: (_localLogoBytes == null &&
                                        _workspace?.logoUrl == null)
                                    ? Text(
                                        (_workspace?.name ?? 'W')
                                            .substring(0, 1)
                                            .toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 28,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      )
                                    : null,
                              ),
                              if (_isUploadingLogo)
                                const Positioned.fill(
                                  child: CircleAvatar(
                                    backgroundColor: Colors.black54,
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: kCardDark,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: kBorderDark),
                                    ),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      size: 16,
                                      color: kTextMuted,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (_workspace?.logoUrl != null)
                          TextButton(
                            onPressed: _deleteLogo,
                            child: const Text(
                              'Remove Logo',
                              style: TextStyle(
                                color: kErrorColor,
                                fontSize: 12,
                              ),
                            ),
                          )
                        else
                          Text(
                            'Tap to upload logo',
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: kTextMuted),
                          ),
                      ],
                    ),
                  ),

                  // Extracted logo preview
                  if (_extractedLogoUrl != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF7C3AED).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.auto_awesome,
                                  size: 16, color: Color(0xFF7C3AED)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Logo detected from your website',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF7C3AED),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close, size: 16),
                                onPressed: () =>
                                    setState(() => _extractedLogoUrl = null),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                    minWidth: 24, minHeight: 24),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.network(
                              _extractedLogoUrl!,
                              height: 64,
                              errorBuilder: (_, __, ___) => Container(
                                height: 64,
                                width: 64,
                                color: kBorderDark,
                                child: const Icon(Icons.broken_image,
                                    color: kTextMuted),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () async {
                                try {
                                  await ApiService().updateWorkspace(
                                    widget.workspaceId,
                                    {'logo_url': _extractedLogoUrl},
                                  );
                                  setState(() => _extractedLogoUrl = null);
                                  await _loadWorkspace();
                                  if (mounted) {
                                    showSuccessSnackbar(
                                        context, 'Logo applied');
                                  }
                                } catch (e) {
                                  if (mounted) {
                                    showErrorSnackbar(
                                        context, e.toString());
                                  }
                                }
                              },
                              icon: const Icon(Icons.check, size: 16),
                              label: const Text('Use This Logo'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF7C3AED),
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  Text('Workspace Details',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 16),

                  ZupaTextField(
                    label: 'Name',
                    controller: _nameCtrl,
                    hint: 'Workspace name',
                  ),
                  const SizedBox(height: 12),
                  ZupaTextField(
                    label: 'Website URL',
                    controller: _urlCtrl,
                    hint: 'https://yourcompany.com',
                    keyboardType: TextInputType.url,
                  ),

                  // Research button — shown when URL is non-empty
                  if (_urlCtrl.text.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    ZupaButton(
                      label: _isResearching
                          ? 'Analysing...'
                          : 'Analyse Company',
                      variant: ZupaButtonVariant.secondary,
                      leadingIcon: _isResearching
                          ? null
                          : const Icon(Icons.auto_awesome, size: 18),
                      onPressed:
                          _isResearching ? null : _analyseCompany,
                      isLoading: _isResearching,
                    ),
                  ],

                  const SizedBox(height: 12),
                  ZupaTextField(
                    label: 'Industry',
                    controller: _industryCtrl,
                    hint: 'e.g. SaaS, E-commerce',
                  ),
                  const SizedBox(height: 12),
                  ZupaTextField(
                    label: 'Description',
                    controller: _descCtrl,
                    hint: 'What does your business do?',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  ZupaTextField(
                    label: 'Target Audience',
                    controller: _audienceCtrl,
                    hint: 'Who are your customers?',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  ZupaTextField(
                    label: 'Brand Voice',
                    controller: _brandVoiceCtrl,
                    hint: 'e.g. Professional, Friendly, Bold',
                    maxLines: 2,
                  ),

                  const SizedBox(height: 24),

                  ZupaButton(
                    label: 'Save Changes',
                    onPressed: _isLoading ? null : _save,
                    isLoading: _isLoading,
                  ),

                  // Visual Brand DNA section
                  const SizedBox(height: 32),
                  Text('Visual Brand DNA',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(
                    'Helps ZUPA generate visually consistent content.',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6)),
                  ),
                  const SizedBox(height: 16),
                  ZupaTextField(
                    label: 'Brand Colors',
                    controller: _brandColorsCtrl,
                    hint: '#FF5733, #2C3E50',
                  ),
                  const SizedBox(height: 12),
                  ZupaTextField(
                    label: 'Visual Style',
                    controller: _visualStyleCtrl,
                    hint: 'Minimalist, Bold, Corporate',
                  ),
                  const SizedBox(height: 12),
                  ZupaTextField(
                    label: 'Visual Mood',
                    controller: _visualMoodCtrl,
                    hint: 'Professional, Energetic, Calm',
                  ),
                  const SizedBox(height: 12),
                  ZupaTextField(
                    label: 'Photography Style',
                    controller: _photographyStyleCtrl,
                    hint: 'Lifestyle, Product shots, Abstract',
                  ),
                  const SizedBox(height: 12),
                  ZupaTextField(
                    label: 'Logo Description',
                    controller: _logoDescCtrl,
                    maxLines: 2,
                    hint: 'Describe your logo briefly',
                  ),

                  // Services section
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Text('Services (${_services.length})',
                          style: theme.textTheme.titleMedium),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.add),
                        tooltip: 'Add service',
                        onPressed: _showAddServiceSheet,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_services.isEmpty)
                    Text(
                      'No services yet. Add services to generate service-specific content.',
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.55)),
                    )
                  else
                    ..._services.map((s) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ListTile(
                            title: Text(s.name),
                            subtitle: s.description != null
                                ? Text(s.description!)
                                : null,
                            tileColor:
                                theme.colorScheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 20),
                              color: theme.colorScheme.error,
                              onPressed: () => _deleteService(s),
                            ),
                          ),
                        )),

                  // Personas navigation tile
                  const SizedBox(height: 24),
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.people_outline),
                      title: const Text('Audience Personas'),
                      subtitle: const Text(
                          'Define customer personas for targeted content'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push(
                          '/settings/workspaces/${widget.workspaceId}/personas'),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Danger zone
                  ZupaButton(
                    label: 'Delete Workspace',
                    variant: ZupaButtonVariant.danger,
                    onPressed: () => _confirmDelete(context),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Workspace'),
        content: const Text(
            'This will delete the workspace and all its data. This action can be recovered within 30 days.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kErrorColor),
            onPressed: () async {
              Navigator.pop(ctx);
              await ref
                  .read(workspaceProvider.notifier)
                  .deleteWorkspace(widget.workspaceId);
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
