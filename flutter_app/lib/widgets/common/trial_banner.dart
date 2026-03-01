import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../providers/workspace_provider.dart';

class TrialBanner extends ConsumerWidget {
  const TrialBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sub = ref.watch(subscriptionProvider);

    if (sub == null || !sub.isTrial) return const SizedBox.shrink();
    if (sub.trialEnded) return const SizedBox.shrink();

    final days = sub.trialDaysRemaining;
    final isUrgent = days <= 3;

    return GestureDetector(
      onTap: () => context.push('/settings/subscription'),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isUrgent
              ? kWarningColor.withValues(alpha: 0.15)
              : kPrimaryColor.withValues(alpha: 0.1),
          border: Border(
            bottom: BorderSide(
              color: isUrgent
                  ? kWarningColor.withValues(alpha: 0.4)
                  : kPrimaryColor.withValues(alpha: 0.3),
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(
              isUrgent ? Icons.warning_amber_rounded : Icons.access_time,
              size: 16,
              color: isUrgent ? kWarningColor : kPrimaryColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                days == 0
                    ? 'Trial expires today — upgrade to continue'
                    : '$days day${days == 1 ? '' : 's'} left in trial',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: isUrgent ? kWarningColor : kPrimaryColor,
                ),
              ),
            ),
            Text(
              'Upgrade',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isUrgent ? kWarningColor : kPrimaryColor,
                decoration: TextDecoration.underline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
