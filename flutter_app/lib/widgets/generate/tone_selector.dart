import 'package:flutter/material.dart';

class ToneSelector extends StatelessWidget {
  final String? selectedTone;
  final List<Map<String, dynamic>> tones;
  final void Function(String?) onChanged;

  const ToneSelector({
    super.key,
    required this.selectedTone,
    required this.tones,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Tone', style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: cs.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: cs.outline.withValues(alpha: 0.5)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: selectedTone,
              isExpanded: true,
              dropdownColor: cs.surface,
              hint: Text(
                'Auto (AI decides)',
                style: theme.textTheme.bodyMedium,
              ),
              items: [
                const DropdownMenuItem(
                  value: null,
                  child: Text('Auto (AI decides)'),
                ),
                ...tones.map((tone) => DropdownMenuItem(
                      value: tone['id'] as String,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(tone['name'] as String),
                          if (tone['description'] != null)
                            Text(
                              tone['description'] as String,
                              style: theme.textTheme.bodySmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                        ],
                      ),
                    )),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
