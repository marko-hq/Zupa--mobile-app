import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../models/workspace.dart';
import '../../providers/workspace_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common/marko_button.dart';
import '../../widgets/common/marko_text_field.dart';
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
  Workspace? _workspace;
  List<WorkspaceService> _services = [];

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

  Future<void> _researchCompany() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) return;
    setState(() => _isResearching = true);
    try {
      final ws =
          await ApiService().researchCompany(widget.workspaceId, url);
      _populateControllers(ws);
      _workspace = ws;
      if (mounted) {
        showSuccessSnackbar(context, 'Company researched successfully');
      }
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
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
                                await ApiService().createWorkspaceService(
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
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle,
                              color: kSuccessColor, size: 16),
                          const SizedBox(width: 6),
                          const Text(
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

                  Text('Workspace Details',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 16),

                  MarkoTextField(
                    label: 'Name',
                    controller: _nameCtrl,
                    hint: 'Workspace name',
                  ),
                  const SizedBox(height: 12),
                  MarkoTextField(
                    label: 'Website URL',
                    controller: _urlCtrl,
                    hint: 'https://yourcompany.com',
                    keyboardType: TextInputType.url,
                  ),

                  // Research button — shown when URL is non-empty
                  if (_urlCtrl.text.trim().isNotEmpty) ...[
                    const SizedBox(height: 10),
                    MarkoButton(
                      label: _isResearching
                          ? 'Researching...'
                          : 'Research Company',
                      variant: MarkoButtonVariant.secondary,
                      leadingIcon: _isResearching
                          ? null
                          : const Icon(Icons.search, size: 18),
                      onPressed:
                          _isResearching ? null : _researchCompany,
                      isLoading: _isResearching,
                    ),
                  ],

                  const SizedBox(height: 12),
                  MarkoTextField(
                    label: 'Industry',
                    controller: _industryCtrl,
                    hint: 'e.g. SaaS, E-commerce',
                  ),
                  const SizedBox(height: 12),
                  MarkoTextField(
                    label: 'Description',
                    controller: _descCtrl,
                    hint: 'What does your business do?',
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  MarkoTextField(
                    label: 'Target Audience',
                    controller: _audienceCtrl,
                    hint: 'Who are your customers?',
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  MarkoTextField(
                    label: 'Brand Voice',
                    controller: _brandVoiceCtrl,
                    hint: 'e.g. Professional, Friendly, Bold',
                    maxLines: 2,
                  ),

                  const SizedBox(height: 24),

                  MarkoButton(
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
                    'Helps MARKO generate visually consistent content.',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6)),
                  ),
                  const SizedBox(height: 16),
                  MarkoTextField(
                    label: 'Brand Colors',
                    controller: _brandColorsCtrl,
                    hint: '#FF5733, #2C3E50',
                  ),
                  const SizedBox(height: 12),
                  MarkoTextField(
                    label: 'Visual Style',
                    controller: _visualStyleCtrl,
                    hint: 'Minimalist, Bold, Corporate',
                  ),
                  const SizedBox(height: 12),
                  MarkoTextField(
                    label: 'Visual Mood',
                    controller: _visualMoodCtrl,
                    hint: 'Professional, Energetic, Calm',
                  ),
                  const SizedBox(height: 12),
                  MarkoTextField(
                    label: 'Photography Style',
                    controller: _photographyStyleCtrl,
                    hint: 'Lifestyle, Product shots, Abstract',
                  ),
                  const SizedBox(height: 12),
                  MarkoTextField(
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
                  MarkoButton(
                    label: 'Delete Workspace',
                    variant: MarkoButtonVariant.danger,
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
