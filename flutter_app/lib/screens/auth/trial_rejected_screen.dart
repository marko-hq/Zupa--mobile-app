import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/marko_button.dart';

class TrialRejectedScreen extends ConsumerWidget {
  const TrialRejectedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: kErrorColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.block,
                    color: kErrorColor, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                'Account Access Denied',
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Our system detected that your device has been associated with a previous trial account. To maintain fairness, each user is limited to one trial.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: theme.colorScheme.outline.withValues(alpha: 0.3)),
                ),
                child: Text(
                  'If you believe this is a mistake, please contact support at support@marko-agent.ai',
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 32),
              MarkoButton(
                label: 'Contact Support',
                onPressed: () {
                  // Could open email app
                },
              ),
              const SizedBox(height: 12),
              MarkoButton(
                label: 'Sign Out',
                variant: MarkoButtonVariant.ghost,
                onPressed: () =>
                    ref.read(authProvider.notifier).logout(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
