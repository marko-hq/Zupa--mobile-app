import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../providers/workspace_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final sub = ref.watch(subscriptionProvider);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // Profile header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: cs.primary.withValues(alpha: 0.2),
                  backgroundImage: user?.avatarUrl != null
                      ? NetworkImage(user!.avatarUrl!)
                      : null,
                  child: user?.avatarUrl == null
                      ? Text(
                          user?.fullName?.substring(0, 1).toUpperCase() ??
                              user?.email.substring(0, 1).toUpperCase() ??
                              '?',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: cs.primary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user?.fullName ?? 'User',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        user?.email ?? '',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (sub != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      sub.tierDisplayName,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const Divider(),

          // Menu items
          _SettingsTile(
            icon: Icons.person_outline,
            label: 'Profile',
            subtitle: 'Edit name and avatar',
            onTap: () => context.push('/settings/profile'),
          ),
          _SettingsTile(
            icon: Icons.business_outlined,
            label: 'Workspaces',
            subtitle: 'Manage brand workspaces',
            onTap: () => context.push('/settings/workspaces'),
          ),
          _SettingsTile(
            icon: Icons.bookmark_outline,
            label: 'Saved Prompts',
            subtitle: 'Manage prompt templates',
            onTap: () => context.push('/settings/prompts'),
          ),
          _SettingsTile(
            icon: Icons.link_outlined,
            label: 'Connections',
            subtitle: 'Social media accounts',
            onTap: () => context.push('/settings/connections'),
          ),
          _SettingsTile(
            icon: Icons.tune_outlined,
            label: 'Preferences',
            subtitle: 'Default tone, platforms, notifications',
            onTap: () => context.push('/settings/preferences'),
          ),

          const Divider(),

          _SettingsTile(
            icon: Icons.workspace_premium_outlined,
            label: 'Subscription',
            subtitle: sub != null
                ? '${sub.tierDisplayName} — ${sub.generationsRemaining}/${sub.generationLimit} generations left'
                : 'Manage plan',
            onTap: () => context.push('/settings/subscription'),
          ),

          const Divider(),

          _SettingsTile(
            icon: Icons.logout,
            label: 'Sign Out',
            isDestructive: true,
            onTap: () => _confirmLogout(context, ref),
          ),

          const SizedBox(height: 32),

          Center(
            child: Text(
              'MARKO v1.0.0',
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authProvider.notifier).logout();
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;
  final bool isDestructive;

  const _SettingsTile({
    required this.icon,
    required this.label,
    this.subtitle,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = isDestructive ? cs.error : null;

    return ListTile(
      leading: Icon(icon, color: color ?? cs.onSurface.withValues(alpha: 0.7)),
      title: Text(
        label,
        style: TextStyle(color: color, fontWeight: FontWeight.w500),
      ),
      subtitle: subtitle != null ? Text(subtitle!) : null,
      trailing: isDestructive ? null : const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }
}
