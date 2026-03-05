import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../providers/auth_provider.dart';
import '../../providers/workspace_provider.dart';
import '../../widgets/common/zupa_button.dart';
import '../../widgets/common/zupa_text_field.dart';
import '../../widgets/common/zupa_logo.dart';
import 'google_auth_webview.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _error;
  bool _success = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() => _error = null);

    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final confirm = _confirmCtrl.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Please fill in all fields');
      return;
    }
    if (password != confirm) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    if (password.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters');
      return;
    }

    await ref.read(authProvider.notifier).register(
          email: email,
          password: password,
          fullName: name,
        );

    final authState = ref.read(authProvider);
    if (authState.error != null) {
      setState(() => _error = authState.error);
      return;
    }

    setState(() => _success = true);
  }

  Future<void> _handleGoogleLogin() async {
    setState(() => _error = null);
    try {
      final code = await signInWithGoogle();
      if (code == null || !mounted) return;

      await ref.read(authProvider.notifier).loginWithGoogle(code);

      final authState = ref.read(authProvider);
      if (authState.error != null) {
        if (mounted) setState(() => _error = authState.error);
        return;
      }

      if (authState.user != null) {
        ref.read(workspaceProvider.notifier).loadWorkspaces();
        ref.read(workspaceProvider.notifier).loadSubscription();
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authProvider);

    if (_success) {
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
                    color: Colors.green.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.email_outlined,
                      color: Colors.green, size: 40),
                ),
                const SizedBox(height: 24),
                Text('Check your email', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 12),
                Text(
                  'We sent a verification link to ${_emailCtrl.text.trim()}. Click the link to activate your account.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 32),
                ZupaButton(
                  label: 'Back to Sign In',
                  variant: ZupaButtonVariant.secondary,
                  onPressed: () => context.go('/auth/login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── ZUPA Logo ─────────────────────────────────────────────────
              const ZupaLogo(),

              const SizedBox(height: 32),

              // ── Card ──────────────────────────────────────────────────────
              Container(
                decoration: BoxDecoration(
                  color: kCardDark,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: kBorderDark),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Join ZUPA', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Start generating psychology-optimized social posts',
                      style: theme.textTheme.bodyMedium,
                    ),

                    const SizedBox(height: 20),

                    // Error banner
                    if (_error != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: kErrorColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: kErrorColor.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: kErrorColor, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _error!,
                                style: const TextStyle(
                                    color: kErrorColor, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    ZupaTextField(
                      label: 'Full Name',
                      hint: 'Jane Smith',
                      controller: _nameCtrl,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    ZupaTextField(
                      label: 'Email',
                      hint: 'you@company.com',
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 16),
                    ZupaTextField(
                      label: 'Password',
                      hint: 'Min. 8 characters',
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.next,
                      suffix: IconButton(
                        icon: Icon(_obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),
                    const SizedBox(height: 16),
                    ZupaTextField(
                      label: 'Confirm Password',
                      hint: 'Repeat password',
                      controller: _confirmCtrl,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _register(),
                      suffix: IconButton(
                        icon: Icon(_obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setState(
                            () => _obscureConfirm = !_obscureConfirm),
                      ),
                    ),

                    const SizedBox(height: 24),

                    ZupaButton(
                      label: 'Create Account',
                      onPressed: authState.isLoading ? null : _register,
                      isLoading: authState.isLoading,
                    ),

                    const SizedBox(height: 20),

                    // ── "or" divider ─────────────────────────────────────
                    Row(
                      children: [
                        const Expanded(child: Divider(color: kBorderDark)),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          child: Text('or', style: theme.textTheme.bodySmall),
                        ),
                        const Expanded(child: Divider(color: kBorderDark)),
                      ],
                    ),

                    const SizedBox(height: 20),

                    OutlinedButton(
                      onPressed:
                          authState.isLoading ? null : _handleGoogleLogin,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _GoogleColorIcon(),
                          const SizedBox(width: 10),
                          const Text('Continue with Google'),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Already have an account? ',
                            style: theme.textTheme.bodyMedium),
                        TextButton(
                          onPressed: () => context.pop(),
                          child: const Text('Sign in'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Reused Google "G" colour icon.
class _GoogleColorIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: 18,
      child: CustomPaint(painter: _GLogoPainter()),
    );
  }
}

class _GLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final cx = r;
    final cy = r;
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);

    void arc(Color color, double startDeg, double sweepDeg) {
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.28;
      canvas.drawArc(rect.deflate(size.width * 0.14),
          _deg(startDeg), _deg(sweepDeg), false, paint);
    }

    arc(const Color(0xFF4285F4), -12, 102);
    arc(const Color(0xFF34A853), 90, 90);
    arc(const Color(0xFFFBBC05), 180, 90);
    arc(const Color(0xFFEA4335), 270, 78);

    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = size.width * 0.28
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(cx, cy), Offset(cx + r * 0.75, cy), barPaint);
  }

  double _deg(double d) => d * 3.14159265 / 180;

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
