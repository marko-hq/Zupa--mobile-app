import 'package:flutter/material.dart';

import '../../core/constants.dart';

class PlatformSelector extends StatelessWidget {
  final List<String> selected;
  final int maxSelectable;
  final void Function(String platform, bool isSelected) onToggle;

  const PlatformSelector({
    super.key,
    required this.selected,
    required this.maxSelectable,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Platforms',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(width: 8),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .primary
                    .withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${selected.length}/$maxSelectable',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: kPlatforms.map((platform) {
            final isSelected = selected.contains(platform);
            final isDisabled =
                !isSelected && selected.length >= maxSelectable;
            final color = kPlatformColors[platform] ?? kPrimaryColor;

            return GestureDetector(
              onTap: isDisabled
                  ? null
                  : () => onToggle(platform, !isSelected),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withValues(alpha: 0.15)
                      : Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: isSelected
                        ? color
                        : isDisabled
                            ? Colors.grey.withValues(alpha: 0.3)
                            : Theme.of(context)
                                .colorScheme
                                .outline
                                .withValues(alpha: 0.5),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      kPlatformIcons[platform] ?? Icons.public,
                      size: 16,
                      color: isSelected
                          ? color
                          : isDisabled
                              ? Colors.grey.withValues(alpha: 0.5)
                              : Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      kPlatformLabels[platform] ?? platform,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: isSelected
                            ? color
                            : isDisabled
                                ? Colors.grey.withValues(alpha: 0.5)
                                : Theme.of(context)
                                    .colorScheme
                                    .onSurface
                                    .withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
