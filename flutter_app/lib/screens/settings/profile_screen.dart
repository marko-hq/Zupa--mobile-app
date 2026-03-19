import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common/zupa_button.dart';
import '../../widgets/common/zupa_text_field.dart';
import '../../widgets/common/error_snackbar.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _currentPwCtrl = TextEditingController();
  final _newPwCtrl = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    _nameCtrl.text = user?.fullName ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _currentPwCtrl.dispose();
    _newPwCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateProfile() async {
    await ref.read(authProvider.notifier).updateProfile(
          fullName: _nameCtrl.text.trim(),
        );
    if (mounted) showSuccessSnackbar(context, 'Profile updated');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    final authState = ref.watch(authProvider);
    final cs = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Avatar
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: cs.primary.withValues(alpha: 0.2),
                    backgroundImage: user?.avatarUrl != null
                        ? NetworkImage(user!.avatarUrl!)
                        : null,
                    child: user?.avatarUrl == null
                        ? Text(
                            user?.fullName?.substring(0, 1).toUpperCase() ??
                                '?',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w700,
                              color: cs.primary,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(user?.email ?? '', style: theme.textTheme.bodySmall),
                ],
              ),
            ),

            const SizedBox(height: 24),
            Text('Personal Info', style: theme.textTheme.titleMedium),
            const SizedBox(height: 16),

            ZupaTextField(
              label: 'Full Name',
              controller: _nameCtrl,
              hint: 'Your name',
            ),

            const SizedBox(height: 16),

            ZupaButton(
              label: 'Update Profile',
              onPressed: authState.isLoading ? null : _updateProfile,
              isLoading: authState.isLoading,
            ),

            if (user?.hasPassword == true) ...[
              const SizedBox(height: 32),
              Text('Change Password', style: theme.textTheme.titleMedium),
              const SizedBox(height: 16),

              ZupaTextField(
                label: 'Current Password',
                controller: _currentPwCtrl,
                obscureText: _obscureCurrent,
                suffix: IconButton(
                  icon: Icon(_obscureCurrent
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () =>
                      setState(() => _obscureCurrent = !_obscureCurrent),
                ),
              ),
              const SizedBox(height: 12),
              ZupaTextField(
                label: 'New Password',
                controller: _newPwCtrl,
                obscureText: _obscureNew,
                suffix: IconButton(
                  icon: Icon(_obscureNew
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined),
                  onPressed: () =>
                      setState(() => _obscureNew = !_obscureNew),
                ),
              ),
              const SizedBox(height: 16),
              ZupaButton(
                label: 'Change Password',
                variant: ZupaButtonVariant.secondary,
                onPressed: _currentPwCtrl.text.isEmpty || _newPwCtrl.text.isEmpty
                    ? null
                    : () async {
                        try {
                          await ApiService().changePassword(
                            currentPassword: _currentPwCtrl.text,
                            newPassword: _newPwCtrl.text,
                          );
                          if (mounted) {
                            showSuccessSnackbar(context, 'Password changed');
                            _currentPwCtrl.clear();
                            _newPwCtrl.clear();
                          }
                        } catch (e) {
                          if (mounted) {
                            showErrorSnackbar(context, e.toString());
                          }
                        }
                      },
              ),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
