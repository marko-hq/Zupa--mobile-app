import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/workspace.dart';
import '../../providers/workspace_provider.dart';
import '../../widgets/common/error_snackbar.dart';

class PersonasScreen extends ConsumerStatefulWidget {
  final String workspaceId;

  const PersonasScreen({super.key, required this.workspaceId});

  @override
  ConsumerState<PersonasScreen> createState() => _PersonasScreenState();
}

class _PersonasScreenState extends ConsumerState<PersonasScreen> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      await ref
          .read(workspaceProvider.notifier)
          .reloadPersonas(widget.workspaceId);
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _generatePersonas() async {
    setState(() => _isLoading = true);
    try {
      await ref
          .read(workspaceProvider.notifier)
          .generatePersonas(widget.workspaceId);
      // Reload to ensure UI reflects generated personas
      await ref
          .read(workspaceProvider.notifier)
          .reloadPersonas(widget.workspaceId);
      if (mounted) showSuccessSnackbar(context, 'Personas generated');
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deletePersona(String personaId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Persona'),
        content: const Text('Delete this persona? This cannot be undone.'),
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

    await ref
        .read(workspaceProvider.notifier)
        .deletePersona(widget.workspaceId, personaId);
    if (mounted) showSuccessSnackbar(context, 'Persona deleted');
  }

  Future<void> _setPrimary(String personaId) async {
    await ref
        .read(workspaceProvider.notifier)
        .setPrimaryPersona(widget.workspaceId, personaId);
    if (mounted) showSuccessSnackbar(context, 'Primary persona set');
  }

  void _showPersonaForm({WorkspacePersona? existing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _PersonaFormSheet(
        workspaceId: widget.workspaceId,
        existing: existing,
        onSaved: () {
          Navigator.pop(ctx);
          showSuccessSnackbar(
              context, existing == null ? 'Persona created' : 'Persona updated');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final personas = ref.watch(workspacePersonasProvider);
    final sub = ref.watch(subscriptionProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Audience Personas'),
        actions: [
          if (sub?.canUseCompanyIntelligence == true)
            IconButton(
              tooltip: 'AI Generate',
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.auto_awesome_outlined),
              onPressed: _isLoading ? null : _generatePersonas,
            ),
          IconButton(
            tooltip: 'Add Persona',
            icon: const Icon(Icons.add),
            onPressed: () => _showPersonaForm(),
          ),
        ],
      ),
      body: _isLoading && personas.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : personas.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_outline,
                            size: 48,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.3)),
                        const SizedBox(height: 16),
                        const Text('No personas yet',
                            style: TextStyle(fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(
                          'Create personas to tailor content to specific audiences.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: personas.length,
                  itemBuilder: (ctx, i) => _PersonaCard(
                    persona: personas[i],
                    onEdit: () => _showPersonaForm(existing: personas[i]),
                    onDelete: () => _deletePersona(personas[i].id),
                    onSetPrimary: () => _setPrimary(personas[i].id),
                  ),
                ),
    );
  }
}

class _PersonaCard extends StatelessWidget {
  final WorkspacePersona persona;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetPrimary;

  const _PersonaCard({
    required this.persona,
    required this.onEdit,
    required this.onDelete,
    required this.onSetPrimary,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        leading: persona.isPrimary
            ? const Icon(Icons.star, color: Colors.amber, size: 20)
            : const Icon(Icons.person_outline, size: 20),
        title: Text(persona.name,
            style: theme.textTheme.titleSmall),
        subtitle: persona.description != null
            ? Text(
                persona.description!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              )
            : null,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') onEdit();
            if (value == 'primary') onSetPrimary();
            if (value == 'delete') onDelete();
          },
          itemBuilder: (ctx) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            if (!persona.isPrimary)
              const PopupMenuItem(
                  value: 'primary', child: Text('Set as Primary')),
            const PopupMenuItem(
              value: 'delete',
              child: Text('Delete',
                  style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (persona.ageRange != null)
                  _DetailRow('Age Range', persona.ageRange!),
                if (persona.seniorityLevel != null)
                  _DetailRow('Seniority', persona.seniorityLevel!),
                if (persona.jobTitles.isNotEmpty)
                  _DetailRow('Job Titles', persona.jobTitles.join(', ')),
                if (persona.industries.isNotEmpty)
                  _DetailRow('Industries', persona.industries.join(', ')),
                if (persona.locationTendency != null)
                  _DetailRow('Location', persona.locationTendency!),
                if (persona.motivations.isNotEmpty)
                  _DetailRow('Motivations', persona.motivations.join(', ')),
                if (persona.frustrations.isNotEmpty)
                  _DetailRow('Frustrations', persona.frustrations.join(', ')),
                if (persona.values.isNotEmpty)
                  _DetailRow('Values', persona.values.join(', ')),
                if (persona.aspirations.isNotEmpty)
                  _DetailRow('Aspirations', persona.aspirations.join(', ')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(value, style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}

// ─── Persona Form Sheet ────────────────────────────────────────────────────

class _PersonaFormSheet extends ConsumerStatefulWidget {
  final String workspaceId;
  final WorkspacePersona? existing;
  final VoidCallback onSaved;

  const _PersonaFormSheet({
    required this.workspaceId,
    this.existing,
    required this.onSaved,
  });

  @override
  ConsumerState<_PersonaFormSheet> createState() => _PersonaFormSheetState();
}

class _PersonaFormSheetState extends ConsumerState<_PersonaFormSheet> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _ageRangeCtrl = TextEditingController();
  final _seniorityCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _jobTitleInput = TextEditingController();
  final _industryInput = TextEditingController();
  final _motivationInput = TextEditingController();
  final _frustrationInput = TextEditingController();
  final _valueInput = TextEditingController();
  final _aspirationInput = TextEditingController();

  List<String> _jobTitles = [];
  List<String> _industries = [];
  List<String> _motivations = [];
  List<String> _frustrations = [];
  List<String> _values = [];
  List<String> _aspirations = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    if (p != null) {
      _nameCtrl.text = p.name;
      _descCtrl.text = p.description ?? '';
      _ageRangeCtrl.text = p.ageRange ?? '';
      _seniorityCtrl.text = p.seniorityLevel ?? '';
      _locationCtrl.text = p.locationTendency ?? '';
      _jobTitles = List.from(p.jobTitles);
      _industries = List.from(p.industries);
      _motivations = List.from(p.motivations);
      _frustrations = List.from(p.frustrations);
      _values = List.from(p.values);
      _aspirations = List.from(p.aspirations);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _ageRangeCtrl.dispose();
    _seniorityCtrl.dispose();
    _locationCtrl.dispose();
    _jobTitleInput.dispose();
    _industryInput.dispose();
    _motivationInput.dispose();
    _frustrationInput.dispose();
    _valueInput.dispose();
    _aspirationInput.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Name is required')));
      return;
    }
    setState(() => _isSaving = true);
    final data = {
      'name': _nameCtrl.text.trim(),
      if (_descCtrl.text.trim().isNotEmpty)
        'description': _descCtrl.text.trim(),
      if (_ageRangeCtrl.text.trim().isNotEmpty)
        'age_range': _ageRangeCtrl.text.trim(),
      if (_seniorityCtrl.text.trim().isNotEmpty)
        'seniority_level': _seniorityCtrl.text.trim(),
      if (_locationCtrl.text.trim().isNotEmpty)
        'location_tendency': _locationCtrl.text.trim(),
      'job_titles': _jobTitles,
      'industries': _industries,
      'motivations': _motivations,
      'frustrations': _frustrations,
      'values': _values,
      'aspirations': _aspirations,
    };
    try {
      if (widget.existing != null) {
        await ref.read(workspaceProvider.notifier).updatePersona(
            widget.workspaceId, widget.existing!.id, data);
      } else {
        await ref
            .read(workspaceProvider.notifier)
            .createPersona(widget.workspaceId, data);
      }
      widget.onSaved();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title =
        widget.existing == null ? 'Create Persona' : 'Edit Persona';

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      builder: (ctx, scrollCtrl) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Text(title, style: theme.textTheme.titleMedium),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.all(16),
                children: [
                  // Identity
                  Text('Identity', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Name *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 20),
                  Text('Demographics', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _ageRangeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Age Range',
                      hintText: 'e.g. 25-45',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _seniorityCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Seniority Level',
                      hintText: 'e.g. Manager, Director',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ChipInput(
                    label: 'Job Titles',
                    items: _jobTitles,
                    controller: _jobTitleInput,
                    onAdd: (v) => setState(() => _jobTitles.add(v)),
                    onRemove: (v) =>
                        setState(() => _jobTitles.remove(v)),
                  ),
                  const SizedBox(height: 10),
                  _ChipInput(
                    label: 'Industries',
                    items: _industries,
                    controller: _industryInput,
                    onAdd: (v) => setState(() => _industries.add(v)),
                    onRemove: (v) =>
                        setState(() => _industries.remove(v)),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _locationCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Location',
                      hintText: 'e.g. Urban US',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 20),
                  Text('Psychographics', style: theme.textTheme.labelLarge),
                  const SizedBox(height: 8),
                  _ChipInput(
                    label: 'Motivations',
                    items: _motivations,
                    controller: _motivationInput,
                    onAdd: (v) => setState(() => _motivations.add(v)),
                    onRemove: (v) =>
                        setState(() => _motivations.remove(v)),
                  ),
                  const SizedBox(height: 10),
                  _ChipInput(
                    label: 'Frustrations',
                    items: _frustrations,
                    controller: _frustrationInput,
                    onAdd: (v) =>
                        setState(() => _frustrations.add(v)),
                    onRemove: (v) =>
                        setState(() => _frustrations.remove(v)),
                  ),
                  const SizedBox(height: 10),
                  _ChipInput(
                    label: 'Values',
                    items: _values,
                    controller: _valueInput,
                    onAdd: (v) => setState(() => _values.add(v)),
                    onRemove: (v) => setState(() => _values.remove(v)),
                  ),
                  const SizedBox(height: 10),
                  _ChipInput(
                    label: 'Aspirations',
                    items: _aspirations,
                    controller: _aspirationInput,
                    onAdd: (v) =>
                        setState(() => _aspirations.add(v)),
                    onRemove: (v) =>
                        setState(() => _aspirations.remove(v)),
                  ),

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _save,
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2))
                          : Text(widget.existing == null
                              ? 'Create'
                              : 'Save Changes'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipInput extends StatelessWidget {
  final String label;
  final List<String> items;
  final TextEditingController controller;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  const _ChipInput({
    required this.label,
    required this.items,
    required this.controller,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: InputDecoration(
                  labelText: label,
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 10),
                ),
                onSubmitted: (v) {
                  if (v.trim().isNotEmpty) {
                    onAdd(v.trim());
                    controller.clear();
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () {
                if (controller.text.trim().isNotEmpty) {
                  onAdd(controller.text.trim());
                  controller.clear();
                }
              },
            ),
          ],
        ),
        if (items.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: items
                .map((item) => Chip(
                      label: Text(item,
                          style: const TextStyle(fontSize: 12)),
                      onDeleted: () => onRemove(item),
                      materialTapTargetSize:
                          MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ))
                .toList(),
          ),
        ],
      ],
    );
  }
}
