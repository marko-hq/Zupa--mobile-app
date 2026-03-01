import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/marko_button.dart';

class TrialPendingScreen extends ConsumerWidget {
  const TrialPendingScreen({super.key});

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
                  color: kWarningColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.hourglass_empty_rounded,
                    color: kWarningColor, size: 40),
              ),
              const SizedBox(height: 24),
              Text(
                'Account Under Review',
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                'Your account is being reviewed to prevent abuse. This typically takes a few hours. You\'ll receive an email when approved.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kWarningColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: kWarningColor.withValues(alpha: 0.3)),
                ),
                child: Column(
                  children: [
                    _InfoRow(
                        icon: Icons.timer_outlined,
                        text: 'Usually approved within a few hours'),
                    const SizedBox(height: 8),
                    _InfoRow(
                        icon: Icons.email_outlined,
                        text:
                            'We\'ll email you when your account is ready'),
                    const SizedBox(height: 8),
                    _InfoRow(
                        icon: Icons.security,
                        text:
                            'This helps us prevent trial abuse and keep MARKO fair'),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              MarkoButton(
                label: 'Check Status',
                onPressed: () async {
                  await ref.read(authProvider.notifier).refreshUser();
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

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: kWarningColor),
        const SizedBox(width: 10),
        Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
      ],
    );
  }
}
