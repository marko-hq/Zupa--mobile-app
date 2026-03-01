import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../providers/workspace_provider.dart';

class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(subscriptionProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Subscription'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(workspaceProvider.notifier).loadSubscription(),
          ),
        ],
      ),
      body: sub == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Current plan card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                sub.tierDisplayName,
                                style: TextStyle(
                                  color: cs.primary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (sub.isTrial) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: kWarningColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  'Trial',
                                  style: const TextStyle(
                                    color: kWarningColor,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 16),

                        if (sub.isTrial)
                          _InfoRow(
                            icon: Icons.timer_outlined,
                            label: 'Trial expires',
                            value: sub.trialDaysRemaining == 0
                                ? 'Today'
                                : '${sub.trialDaysRemaining} day${sub.trialDaysRemaining == 1 ? '' : 's'}',
                          ),

                        if (sub.subscriptionStatus != null)
                          _InfoRow(
                            icon: Icons.circle,
                            label: 'Status',
                            value: sub.subscriptionStatus!,
                          ),

                        if (sub.billingCycle != null)
                          _InfoRow(
                            icon: Icons.calendar_today_outlined,
                            label: 'Billing',
                            value: sub.billingCycle!,
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Usage card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Usage This Month',
                            style: theme.textTheme.titleMedium),
                        const SizedBox(height: 16),
                        _UsageBar(
                          label: 'Generations',
                          used: sub.generationsUsed,
                          total: sub.generationLimit,
                        ),
                        const SizedBox(height: 12),
                        if (sub.aiImagesLimit > 0)
                          _UsageBar(
                            label: 'AI Images',
                            used: sub.aiImagesUsed,
                            total: sub.aiImagesLimit,
                          ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Features card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Plan Features',
                            style: theme.textTheme.titleMedium),
                        const SizedBox(height: 16),
                        _FeatureRow(
                            label:
                                '${sub.platformsPerGeneration} platform${sub.platformsPerGeneration > 1 ? 's' : ''} per generation',
                            enabled: true),
                        _FeatureRow(
                            label:
                                '${sub.variationsPerPlatform} variation${sub.variationsPerPlatform > 1 ? 's' : ''} per platform',
                            enabled: true),
                        _FeatureRow(
                            label: '${sub.workspaceLimit} workspace${sub.workspaceLimit > 1 ? 's' : ''}',
                            enabled: true),
                        _FeatureRow(
                            label: 'AI Image Generation',
                            enabled: sub.canUseAiImages),
                        _FeatureRow(
                            label: 'Service-specific posts',
                            enabled: sub.canUseServiceSpecificPosts),
                        _FeatureRow(
                            label: 'Post to Twitter/X',
                            enabled: sub.canPostTwitter),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Upgrade button
                if (!sub.isPro)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          kPrimaryColor.withValues(alpha: 0.8),
                          kPrimaryDark,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Upgrade Your Plan',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Get more generations, platforms, and features',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white70,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            // Payment flow — opens web for Razorpay in Phase 1
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    'Visit marko-agent.ai to upgrade your plan'),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: kPrimaryColor,
                          ),
                          child: const Text('View Plans'),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 32),
              ],
            ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16,
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.5)),
          const SizedBox(width: 8),
          Text('$label: ',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  )),
          Text(value, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _UsageBar extends StatelessWidget {
  final String label;
  final int used;
  final int total;

  const _UsageBar(
      {required this.label, required this.used, required this.total});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final progress = total > 0 ? used / total : 0.0;
    final isAlmostFull = progress > 0.8;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(
              '$used / $total',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: isAlmostFull ? kWarningColor : null,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress.clamp(0.0, 1.0),
            backgroundColor: cs.outline.withValues(alpha: 0.2),
            valueColor: AlwaysStoppedAnimation<Color>(
              isAlmostFull ? kWarningColor : kPrimaryColor,
            ),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  final String label;
  final bool enabled;

  const _FeatureRow({required this.label, required this.enabled});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(
            enabled ? Icons.check_circle : Icons.cancel_outlined,
            size: 18,
            color: enabled ? kSuccessColor : Colors.grey.withValues(alpha: 0.5),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              color: enabled
                  ? null
                  : Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}
