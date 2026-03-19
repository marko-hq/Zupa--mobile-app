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

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() => _error = null);
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Please fill in all fields');
      return;
    }

    await ref.read(authProvider.notifier).login(
          email: email,
          password: password,
          rememberMe: _rememberMe,
        );

    final authState = ref.read(authProvider);
    if (authState.error != null) {
      setState(() => _error = authState.error);
      return;
    }

    if (authState.user != null) {
      ref.read(workspaceProvider.notifier).loadWorkspaces();
      ref.read(workspaceProvider.notifier).loadSubscription();
    }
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
    final isLoading = authState.isLoading;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ── ZUPA Logo + tagline ──────────────────────────────────────
              const ZupaLogo(),
              const SizedBox(height: 12),
              Text(
                'Turbocharge Your Communication to Your Target Audience.',
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),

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
                    Text('Welcome back',
                        style: theme.textTheme.headlineMedium),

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
                      label: 'Email',
                      hint: 'you@company.com',
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                    ),

                    const SizedBox(height: 16),

                    ZupaTextField(
                      label: 'Password',
                      hint: '••••••••',
                      controller: _passwordCtrl,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _login(),
                      suffix: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword),
                      ),
                    ),

                    const SizedBox(height: 8),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: _rememberMe,
                              onChanged: (v) =>
                                  setState(() => _rememberMe = v ?? false),
                            ),
                            const Text('Remember me',
                                style: TextStyle(fontSize: 13)),
                          ],
                        ),
                        TextButton(
                          onPressed: () =>
                              context.push('/auth/forgot-password'),
                          child: const Text('Forgot password?',
                              style: TextStyle(fontSize: 13)),
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Primary CTA — white pill
                    ZupaButton(
                      label: 'Log In',
                      onPressed: isLoading ? null : _login,
                      isLoading: isLoading,
                    ),

                    const SizedBox(height: 20),

                    // ── "or" divider ─────────────────────────────────────
                    Row(
                      children: [
                        const Expanded(child: Divider(color: kBorderDark)),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            'or',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        const Expanded(child: Divider(color: kBorderDark)),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Google outlined button
                    OutlinedButton(
                      onPressed: isLoading ? null : _handleGoogleLogin,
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
                        Text(
                          "Don't have an account? ",
                          style: theme.textTheme.bodyMedium,
                        ),
                        TextButton(
                          onPressed: () => context.push('/auth/register'),
                          child: const Text('Sign up'),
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

/// Simple Google "G" icon built with four colored arcs.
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

    arc(const Color(0xFF4285F4), -12, 102);  // blue top-right
    arc(const Color(0xFF34A853), 90, 90);    // green bottom-right
    arc(const Color(0xFFFBBC05), 180, 90);   // yellow bottom-left
    arc(const Color(0xFFEA4335), 270, 78);   // red top-left

    // Horizontal bar for the "G"
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = size.width * 0.28
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx, cy),
      Offset(cx + r * 0.75, cy),
      barPaint,
    );
  }

  double _deg(double d) => d * 3.14159265 / 180;

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
