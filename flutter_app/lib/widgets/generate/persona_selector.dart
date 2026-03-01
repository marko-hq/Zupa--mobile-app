import 'package:flutter/material.dart';

import '../../core/constants.dart';
import '../../models/workspace.dart';

class PersonaSelector extends StatelessWidget {
  final List<WorkspacePersona> personas;
  final List<String> selectedIds;
  final void Function(List<String>) onChanged;

  const PersonaSelector({
    super.key,
    required this.personas,
    required this.selectedIds,
    required this.onChanged,
  });

  void _showBottomSheet(BuildContext context) {
    final selected = List<String>.from(selectedIds);
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Text(
                    'Select Audience Persona',
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      onChanged(selected);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ListView.builder(
              shrinkWrap: true,
              itemCount: personas.length,
              itemBuilder: (ctx, i) {
                final persona = personas[i];
                final isSelected = selected.contains(persona.id);
                return CheckboxListTile(
                  value: isSelected,
                  title: Row(
                    children: [
                      Text(persona.name),
                      if (persona.isPrimary) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: kPrimaryColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Primary',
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
                  subtitle: persona.description != null
                      ? Text(
                          persona.description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        )
                      : null,
                  activeColor: kPrimaryColor,
                  onChanged: (checked) {
                    setState(() {
                      if (checked == true) {
                        selected.add(persona.id);
                      } else {
                        selected.remove(persona.id);
                      }
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (personas.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final hasSelection = selectedIds.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Audience Persona', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => _showBottomSheet(context),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: hasSelection
                    ? kPrimaryColor
                    : cs.outline.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.people_outline,
                  size: 18,
                  color: hasSelection
                      ? kPrimaryColor
                      : cs.onSurface.withValues(alpha: 0.5),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    hasSelection
                        ? selectedIds.length == 1
                            ? personas
                                .firstWhere((p) => p.id == selectedIds.first,
                                    orElse: () => personas.first)
                                .name
                            : '${selectedIds.length} personas selected'
                        : 'Select persona (optional)',
                    style: TextStyle(
                      fontSize: 14,
                      color: hasSelection
                          ? cs.onSurface
                          : cs.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                Icon(
                  Icons.expand_more,
                  size: 20,
                  color: cs.onSurface.withValues(alpha: 0.5),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
