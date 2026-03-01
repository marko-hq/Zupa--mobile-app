import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common/marko_button.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  final String? token;

  const VerifyEmailScreen({super.key, this.token});

  @override
  ConsumerState<VerifyEmailScreen> createState() =>
      _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  bool _isLoading = false;
  bool _verified = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.token != null) {
      _verify();
    }
  }

  Future<void> _verify() async {
    if (widget.token == null) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await ApiService().verifyEmail(widget.token!);
      // Submit fingerprint after verification
      await ref.read(authProvider.notifier).submitFingerprint();
      await ref.read(authProvider.notifier).refreshUser();
      if (mounted) setState(() => _verified = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isLoading) ...[
                const CircularProgressIndicator(),
                const SizedBox(height: 24),
                Text('Verifying your email...',
                    style: theme.textTheme.bodyMedium),
              ] else if (_verified) ...[
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_outlined,
                      color: Colors.green, size: 40),
                ),
                const SizedBox(height: 24),
                Text('Email Verified!',
                    style: theme.textTheme.headlineMedium),
                const SizedBox(height: 12),
                Text(
                  'Your account is being reviewed. We\'ll notify you when it\'s approved.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 32),
                MarkoButton(
                  label: 'Continue',
                  onPressed: () => context.go('/auth/login'),
                ),
              ] else if (_error != null) ...[
                Icon(Icons.error_outline,
                    color: theme.colorScheme.error, size: 48),
                const SizedBox(height: 24),
                Text('Verification Failed',
                    style: theme.textTheme.headlineMedium),
                const SizedBox(height: 12),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 32),
                MarkoButton(
                  label: 'Back to Sign In',
                  onPressed: () => context.go('/auth/login'),
                ),
              ] else ...[
                Text('No token provided',
                    style: theme.textTheme.bodyMedium),
                const SizedBox(height: 16),
                MarkoButton(
                  label: 'Back to Sign In',
                  onPressed: () => context.go('/auth/login'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
