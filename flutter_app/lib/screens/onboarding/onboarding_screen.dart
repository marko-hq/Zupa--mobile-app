import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../providers/workspace_provider.dart';
import '../../widgets/common/marko_button.dart';
import '../../widgets/common/marko_text_field.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  // Workspace form fields
  final _nameCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _audienceCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _pageCtrl.dispose();
    _nameCtrl.dispose();
    _industryCtrl.dispose();
    _descCtrl.dispose();
    _audienceCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a workspace name')),
      );
      return;
    }

    setState(() => _isLoading = true);
    await ref.read(workspaceProvider.notifier).createWorkspace({
      'name': _nameCtrl.text.trim(),
      'industry': _industryCtrl.text.trim().isNotEmpty
          ? _industryCtrl.text.trim()
          : null,
      'description': _descCtrl.text.trim().isNotEmpty
          ? _descCtrl.text.trim()
          : null,
      'target_audience': _audienceCtrl.text.trim().isNotEmpty
          ? _audienceCtrl.text.trim()
          : null,
    });
    if (mounted) context.go('/generate');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            LinearProgressIndicator(
              value: (_page + 1) / 3,
              backgroundColor: theme.colorScheme.surface,
              valueColor:
                  AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
            ),

            Expanded(
              child: PageView(
                controller: _pageCtrl,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _WelcomePage(
                    onNext: () {
                      setState(() => _page = 1);
                      _pageCtrl.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut);
                    },
                  ),
                  _WorkspacePage(
                    nameCtrl: _nameCtrl,
                    industryCtrl: _industryCtrl,
                    onNext: () {
                      setState(() => _page = 2);
                      _pageCtrl.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeInOut);
                    },
                  ),
                  _AudiencePage(
                    descCtrl: _descCtrl,
                    audienceCtrl: _audienceCtrl,
                    isLoading: _isLoading,
                    onFinish: _finish,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  final VoidCallback onNext;

  const _WelcomePage({required this.onNext});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: kPrimaryColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.auto_awesome,
                color: Colors.white, size: 40),
          ),
          const SizedBox(height: 32),
          Text('Welcome to MARKO', style: theme.textTheme.headlineLarge,
              textAlign: TextAlign.center),
          const SizedBox(height: 16),
          Text(
            'Generate psychology-optimized social media posts powered by Gemini AI and behavioral science.',
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          MarkoButton(label: "Let's Get Started", onPressed: onNext),
        ],
      ),
    );
  }
}

class _WorkspacePage extends StatelessWidget {
  final TextEditingController nameCtrl;
  final TextEditingController industryCtrl;
  final VoidCallback onNext;

  const _WorkspacePage({
    required this.nameCtrl,
    required this.industryCtrl,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text('Set Up Your Workspace', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Tell us about your brand or business',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 32),
          MarkoTextField(
            label: 'Workspace Name *',
            hint: 'My Brand / Company Name',
            controller: nameCtrl,
          ),
          const SizedBox(height: 16),
          MarkoTextField(
            label: 'Industry',
            hint: 'e.g. SaaS, Health & Wellness, E-commerce',
            controller: industryCtrl,
          ),
          const SizedBox(height: 32),
          MarkoButton(label: 'Continue', onPressed: onNext),
        ],
      ),
    );
  }
}

class _AudiencePage extends StatelessWidget {
  final TextEditingController descCtrl;
  final TextEditingController audienceCtrl;
  final bool isLoading;
  final VoidCallback onFinish;

  const _AudiencePage({
    required this.descCtrl,
    required this.audienceCtrl,
    required this.isLoading,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 24),
          Text('Your Audience', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text('Help MARKO generate better content by knowing your audience',
              style: theme.textTheme.bodyMedium),
          const SizedBox(height: 32),
          MarkoTextField(
            label: 'Brand Description',
            hint: 'What does your business do?',
            controller: descCtrl,
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          MarkoTextField(
            label: 'Target Audience',
            hint: 'e.g. Startup founders, Health-conscious millennials',
            controller: audienceCtrl,
            maxLines: 2,
          ),
          const SizedBox(height: 32),
          MarkoButton(
            label: 'Finish Setup',
            onPressed: isLoading ? null : onFinish,
            isLoading: isLoading,
          ),
        ],
      ),
    );
  }
}
