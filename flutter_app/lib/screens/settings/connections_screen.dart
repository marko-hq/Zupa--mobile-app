import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/api_service.dart';
import '../../widgets/common/error_snackbar.dart';

class ConnectionsScreen extends ConsumerStatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  ConsumerState<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends ConsumerState<ConnectionsScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _accounts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final accounts = await ApiService().getSocialAccounts();
      if (mounted) {
        setState(() {
          _accounts = accounts;
        });
      }
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, dynamic>? _accountForPlatform(String platformId) {
    try {
      return _accounts.firstWhere(
          (a) => a['platform'] == platformId || a['provider'] == platformId);
    } catch (_) {
      return null;
    }
  }

  Future<void> _disconnect(String accountId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disconnect Account'),
        content:
            const Text('Are you sure you want to disconnect this account?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await ApiService().disconnectSocialAccount(accountId);
      if (mounted) {
        showSuccessSnackbar(context, 'Account disconnected');
        _load();
      }
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    }
  }

  void _showOAuthInfo(String platformName) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Connect $platformName'),
        content: Text(
            'To connect your $platformName account, please visit marko-agent.ai/settings/connections on a desktop browser.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showTwitterKeysSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _TwitterKeysSheet(onSaved: () {
        Navigator.pop(ctx);
        showSuccessSnackbar(context, 'Twitter API keys saved');
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Connections')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Social Media Accounts',
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Connect your social accounts to post directly from MARKO.',
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.6)),
                  ),
                  const SizedBox(height: 16),
                  ..._buildPlatformCards(),
                ],
              ),
            ),
    );
  }

  List<Widget> _buildPlatformCards() {
    final platformConfigs = [
      {
        'id': 'linkedin',
        'name': 'LinkedIn',
        'icon': Icons.work_outline,
        'isTwitter': false,
      },
      {
        'id': 'twitter',
        'name': 'X (Twitter)',
        'icon': Icons.alternate_email,
        'isTwitter': true,
      },
      {
        'id': 'facebook',
        'name': 'Facebook',
        'icon': Icons.facebook,
        'isTwitter': false,
      },
      {
        'id': 'instagram',
        'name': 'Instagram',
        'icon': Icons.photo_camera_outlined,
        'isTwitter': false,
      },
    ];

    return platformConfigs
        .map((cfg) => _PlatformCard(
              platformId: cfg['id'] as String,
              platformName: cfg['name'] as String,
              icon: cfg['icon'] as IconData,
              isTwitter: cfg['isTwitter'] as bool,
              connectedAccount: _accountForPlatform(cfg['id'] as String),
              onDisconnect: _disconnect,
              onConnectOAuth: () => _showOAuthInfo(cfg['name'] as String),
              onAddTwitterKeys: _showTwitterKeysSheet,
            ))
        .toList();
  }
}

class _PlatformCard extends StatelessWidget {
  final String platformId;
  final String platformName;
  final IconData icon;
  final bool isTwitter;
  final Map<String, dynamic>? connectedAccount;
  final Future<void> Function(String accountId) onDisconnect;
  final VoidCallback onConnectOAuth;
  final VoidCallback onAddTwitterKeys;

  const _PlatformCard({
    required this.platformId,
    required this.platformName,
    required this.icon,
    required this.isTwitter,
    required this.connectedAccount,
    required this.onDisconnect,
    required this.onConnectOAuth,
    required this.onAddTwitterKeys,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isConnected = connectedAccount != null;
    final accountName = connectedAccount?['account_name'] as String? ??
        connectedAccount?['username'] as String?;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon,
                  color: theme.colorScheme.primary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(platformName,
                      style: theme.textTheme.titleSmall),
                  if (isConnected && accountName != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      accountName,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6)),
                    ),
                  ],
                  if (isConnected) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.check_circle,
                            size: 14, color: Colors.green),
                        const SizedBox(width: 4),
                        Text('Connected',
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: Colors.green)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (isConnected)
              TextButton(
                onPressed: () => onDisconnect(
                    connectedAccount!['id'] as String),
                style:
                    TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Disconnect'),
              )
            else if (isTwitter)
              TextButton(
                onPressed: onAddTwitterKeys,
                child: const Text('Add Keys'),
              )
            else
              TextButton(
                onPressed: onConnectOAuth,
                child: const Text('Connect'),
              ),
          ],
        ),
      ),
    );
  }
}

class _TwitterKeysSheet extends StatefulWidget {
  final VoidCallback onSaved;

  const _TwitterKeysSheet({required this.onSaved});

  @override
  State<_TwitterKeysSheet> createState() => _TwitterKeysSheetState();
}

class _TwitterKeysSheetState extends State<_TwitterKeysSheet> {
  final _apiKeyCtrl = TextEditingController();
  final _apiSecretCtrl = TextEditingController();
  final _accessTokenCtrl = TextEditingController();
  final _accessTokenSecretCtrl = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadExistingKeys();
  }

  Future<void> _loadExistingKeys() async {
    try {
      final keys = await ApiService().getUserSocialKeys();
      if (mounted) {
        setState(() {
          _apiKeyCtrl.text = keys['twitter_api_key'] as String? ?? '';
          _apiSecretCtrl.text =
              keys['twitter_api_secret'] as String? ?? '';
          _accessTokenCtrl.text =
              keys['twitter_access_token'] as String? ?? '';
          _accessTokenSecretCtrl.text =
              keys['twitter_access_token_secret'] as String? ?? '';
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _apiSecretCtrl.dispose();
    _accessTokenCtrl.dispose();
    _accessTokenSecretCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await ApiService().updateUserSocialKeys({
        'twitter_api_key': _apiKeyCtrl.text.trim(),
        'twitter_api_secret': _apiSecretCtrl.text.trim(),
        'twitter_access_token': _accessTokenCtrl.text.trim(),
        'twitter_access_token_secret': _accessTokenSecretCtrl.text.trim(),
      });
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

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('X (Twitter) API Keys',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Enter your Twitter Developer API credentials to enable posting.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          _KeyField(label: 'API Key', controller: _apiKeyCtrl),
          const SizedBox(height: 10),
          _KeyField(label: 'API Secret', controller: _apiSecretCtrl),
          const SizedBox(height: 10),
          _KeyField(
              label: 'Access Token', controller: _accessTokenCtrl),
          const SizedBox(height: 10),
          _KeyField(
              label: 'Access Token Secret',
              controller: _accessTokenSecretCtrl),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save Keys'),
            ),
          ),
        ],
      ),
    );
  }
}

class _KeyField extends StatelessWidget {
  final String label;
  final TextEditingController controller;

  const _KeyField({required this.label, required this.controller});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
    );
  }
}
