import 'package:flutter/material.dart';

enum ZupaButtonVariant { primary, secondary, ghost, danger }

class ZupaButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final ZupaButtonVariant variant;
  final Widget? leadingIcon;
  final double? width;
  final double height;

  const ZupaButton({
    super.key,
    required this.label,
    this.onPressed,
    this.isLoading = false,
    this.variant = ZupaButtonVariant.primary,
    this.leadingIcon,
    this.width,
    this.height = 52,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    Widget child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: _foregroundColor(cs),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leadingIcon != null) ...[
                leadingIcon!,
                const SizedBox(width: 8),
              ],
              Text(label),
            ],
          );

    final size = Size(width ?? double.infinity, height);

    switch (variant) {
      case ZupaButtonVariant.primary:
        return SizedBox(
          width: width,
          height: height,
          child: ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(
              minimumSize: size,
              backgroundColor: cs.primary,
              foregroundColor: cs.onPrimary,
            ),
            child: child,
          ),
        );
      case ZupaButtonVariant.secondary:
        return SizedBox(
          width: width,
          height: height,
          child: OutlinedButton(
            onPressed: isLoading ? null : onPressed,
            style: OutlinedButton.styleFrom(
              minimumSize: size,
              foregroundColor: cs.primary,
              side: BorderSide(color: cs.primary),
            ),
            child: child,
          ),
        );
      case ZupaButtonVariant.ghost:
        return SizedBox(
          width: width,
          height: height,
          child: TextButton(
            onPressed: isLoading ? null : onPressed,
            style: TextButton.styleFrom(minimumSize: size),
            child: child,
          ),
        );
      case ZupaButtonVariant.danger:
        return SizedBox(
          width: width,
          height: height,
          child: ElevatedButton(
            onPressed: isLoading ? null : onPressed,
            style: ElevatedButton.styleFrom(
              minimumSize: size,
              backgroundColor: cs.error,
              foregroundColor: cs.onError,
            ),
            child: child,
          ),
        );
    }
  }

  Color _foregroundColor(ColorScheme cs) {
    switch (variant) {
      case ZupaButtonVariant.primary:
        return cs.onPrimary;
      case ZupaButtonVariant.secondary:
      case ZupaButtonVariant.ghost:
        return cs.primary;
      case ZupaButtonVariant.danger:
        return cs.onError;
    }
  }
}
