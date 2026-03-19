import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../providers/workspace_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common/zupa_button.dart';
import '../../widgets/common/zupa_text_field.dart';
import '../../models/workspace.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0; // 0=input, 1=confirm, 2=services, 3=personas
  bool _isLoading = false;
  String? _error;

  // Step 0: Input
  final _urlCtrl = TextEditingController();
  final _contentUrlCtrl = TextEditingController();
  final _additionalInfoCtrl = TextEditingController();

  // Step 1: Confirm (editable AI-analyzed data)
  final _nameCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _audienceCtrl = TextEditingController();
  final _brandVoiceCtrl = TextEditingController();

  // Visual brand data (display-only)
  List<String> _brandColors = [];
  String? _visualStyle;
  String? _visualMood;
  String? _photographyStyle;
  String? _extractedLogoUrl;

  // Step 2: Services
  List<Map<String, String>> _services = [];

  // Step 3: Personas
  String? _createdWorkspaceId;
  bool _isGeneratingPersonas = false;
  List<WorkspacePersona> _generatedPersonas = [];

  @override
  void dispose() {
    _urlCtrl.dispose();
    _contentUrlCtrl.dispose();
    _additionalInfoCtrl.dispose();
    _nameCtrl.dispose();
    _industryCtrl.dispose();
    _descCtrl.dispose();
    _audienceCtrl.dispose();
    _brandVoiceCtrl.dispose();
    super.dispose();
  }

  Future<void> _analyzeCompany() async {
    final url = _urlCtrl.text.trim();
    if (url.isEmpty) {
      setState(() => _error = 'Please enter a company website URL');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // First create a workspace with just the URL
      final ws = await ApiService().createWorkspace({
        'name': _extractDomain(url),
        'company_url': url,
      });
      _createdWorkspaceId = ws.id;

      // Activate it
      await ApiService().activateWorkspace(ws.id);

      // Run company research
      final researchResult = await ApiService().researchCompany(
        ws.id,
        url,
        contentUrl: _contentUrlCtrl.text.trim(),
        manualDescription: _additionalInfoCtrl.text.trim(),
      );

      // Reload workspace to get updated data
      final wsData = await ApiService().getWorkspace(ws.id);
      final researched =
          Workspace.fromJson(wsData['workspace'] as Map<String, dynamic>);

      // Populate editable fields
      _nameCtrl.text = (researched.companyName?.isNotEmpty == true)
          ? researched.companyName!
          : researched.name;
      _industryCtrl.text = researched.industry ?? '';
      _descCtrl.text = researched.description ?? '';
      _audienceCtrl.text = researched.targetAudience ?? '';
      _brandVoiceCtrl.text = researched.brandVoice ?? '';

      // Visual brand from research result
      final brandColors = researchResult['brand_colors'];
      _brandColors = brandColors is List
          ? brandColors.map((e) => e.toString()).toList()
          : researched.brandColors;
      _visualStyle = researchResult['visual_style'] as String? ??
          researched.visualStyle;
      _visualMood = researchResult['visual_mood'] as String? ??
          researched.visualMood;
      _photographyStyle =
          researchResult['photography_style'] as String? ??
              researched.photographyStyle;
      _extractedLogoUrl =
          researchResult['extracted_logo_url'] as String?;

      // Load services (auto-created from research)
      try {
        final services = await ApiService().getWorkspaceServices(ws.id);
        _services = services
            .map((s) => {'name': s.name, 'description': s.description ?? ''})
            .toList();
      } catch (_) {}

      setState(() {
        _isLoading = false;
        _step = 1;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _skipOnboarding() async {
    setState(() => _isLoading = true);
    try {
      // Create a basic workspace
      await ref.read(workspaceProvider.notifier).createWorkspace({
        'name': 'My Workspace',
      });
      if (mounted) context.go('/generate');
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _confirmAndSaveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Company name is required');
      return;
    }
    if (_createdWorkspaceId == null) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await ApiService().updateWorkspace(_createdWorkspaceId!, {
        'name': _nameCtrl.text.trim(),
        'industry': _industryCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'target_audience': _audienceCtrl.text.trim(),
        'brand_voice': _brandVoiceCtrl.text.trim(),
        if (_extractedLogoUrl != null && _extractedLogoUrl!.isNotEmpty)
          'logo_url': _extractedLogoUrl,
      });

      setState(() {
        _isLoading = false;
        _step = 2;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _error = e.toString();
      });
    }
  }

  Future<void> _saveServicesAndContinue() async {
    if (_createdWorkspaceId == null) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    // Services were already created by research — just move to personas
    setState(() {
      _isLoading = false;
      _step = 3;
    });

    // Auto-generate personas
    _generatePersonas();
  }

  Future<void> _generatePersonas() async {
    if (_createdWorkspaceId == null) return;
    setState(() {
      _isGeneratingPersonas = true;
    });

    try {
      final personas = await ApiService().generatePersonas(_createdWorkspaceId!);
      setState(() {
        _generatedPersonas = personas;
        _isGeneratingPersonas = false;
      });
    } catch (e) {
      setState(() {
        _isGeneratingPersonas = false;
        // Non-critical, user can skip
      });
    }
  }

  Future<void> _finishOnboarding() async {
    setState(() => _isLoading = true);
    await ref.read(workspaceProvider.notifier).loadWorkspaces();
    if (mounted) context.go('/generate');
  }

  String _extractDomain(String url) {
    try {
      var host = Uri.parse(url.startsWith('http') ? url : 'https://$url').host;
      host = host.replaceFirst('www.', '');
      return host.split('.').first;
    } catch (_) {
      return url;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final steps = ['Company', 'Profile', 'Services', 'Personas'];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Progress
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Row(
                children: List.generate(steps.length, (i) {
                  final isActive = i <= _step;
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.only(right: i < steps.length - 1 ? 8 : 0),
                      height: 4,
                      decoration: BoxDecoration(
                        color: isActive
                            ? const Color(0xFF7C3AED)
                            : kBorderDark,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // Step label
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  if (_step > 0)
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => setState(() {
                        _step--;
                        _error = null;
                      }),
                    ),
                  Text(
                    'Step ${_step + 1} of ${steps.length}: ${steps[_step]}',
                    style: theme.textTheme.bodySmall?.copyWith(color: kTextMuted),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _buildStep(theme),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep(ThemeData theme) {
    switch (_step) {
      case 0:
        return _buildInputStep(theme);
      case 1:
        return _buildConfirmStep(theme);
      case 2:
        return _buildServicesStep(theme);
      case 3:
        return _buildPersonasStep(theme);
      default:
        return const SizedBox.shrink();
    }
  }

  // ─── Step 0: Company URL Input ──────────────────────────────────────────

  Widget _buildInputStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 16),
        const Icon(Icons.business, size: 48, color: Color(0xFF7C3AED)),
        const SizedBox(height: 16),
        Text(
          "Let's learn about your company",
          style: theme.textTheme.headlineMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          "We'll analyze your website to understand your business and extract your visual brand.",
          style: theme.textTheme.bodyMedium?.copyWith(color: kTextMuted),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        ZupaTextField(
          label: 'Company Website',
          hint: 'https://yourcompany.com',
          controller: _urlCtrl,
        ),
        const SizedBox(height: 16),
        ZupaTextField(
          label: 'Content page URL (optional)',
          hint: 'e.g., /home or /about',
          controller: _contentUrlCtrl,
        ),
        const SizedBox(height: 4),
        Text(
          'Use this if your site is a React app or your info is on a specific page',
          style: theme.textTheme.bodySmall?.copyWith(color: kTextMuted),
        ),
        const SizedBox(height: 16),
        ZupaTextField(
          label: 'About your company (optional)',
          hint: 'Describe what your company does, services, target customers...',
          controller: _additionalInfoCtrl,
          maxLines: 3,
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(color: kErrorColor)),
        ],
        const SizedBox(height: 24),
        ZupaButton(
          label: 'Analyse My Company',
          onPressed: _isLoading ? null : _analyzeCompany,
          isLoading: _isLoading,
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: _isLoading ? null : _skipOnboarding,
          child: const Text('Skip for now'),
        ),
      ],
    );
  }

  // ─── Step 1: Confirm Profile ────────────────────────────────────────────

  Widget _buildConfirmStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Confirm Your Profile', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'We analyzed your website. Review and edit the details below.',
          style: theme.textTheme.bodyMedium?.copyWith(color: kTextMuted),
        ),
        const SizedBox(height: 24),

        // Extracted logo preview
        if (_extractedLogoUrl != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF7C3AED).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF7C3AED).withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.auto_awesome,
                        size: 16, color: Color(0xFF7C3AED)),
                    const SizedBox(width: 8),
                    Text(
                      'Logo detected from your website',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF7C3AED),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    _extractedLogoUrl!,
                    height: 64,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'This logo will be saved with your workspace',
                  style: theme.textTheme.bodySmall?.copyWith(color: kTextMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        ZupaTextField(label: 'Company Name *', controller: _nameCtrl),
        const SizedBox(height: 12),
        ZupaTextField(label: 'Industry', controller: _industryCtrl),
        const SizedBox(height: 12),
        ZupaTextField(
            label: 'Description', controller: _descCtrl, maxLines: 3),
        const SizedBox(height: 12),
        ZupaTextField(
            label: 'Target Audience', controller: _audienceCtrl, maxLines: 2),
        const SizedBox(height: 12),
        ZupaTextField(
            label: 'Brand Voice', controller: _brandVoiceCtrl),

        // Visual Brand DNA preview
        if (_brandColors.isNotEmpty || _visualStyle != null) ...[
          const SizedBox(height: 24),
          Text('Visual Brand DNA', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kCardDark,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kBorderDark),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_brandColors.isNotEmpty) ...[
                  Text('Brand Colors', style: theme.textTheme.bodySmall?.copyWith(color: kTextMuted)),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    children: _brandColors.map((c) {
                      Color? color;
                      try {
                        color = Color(int.parse(c.replaceFirst('#', '0xFF')));
                      } catch (_) {}
                      return Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color ?? kBorderDark,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: kBorderDark),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_visualStyle != null)
                  _brandInfoRow('Visual Style', _visualStyle!),
                if (_visualMood != null)
                  _brandInfoRow('Mood', _visualMood!),
                if (_photographyStyle != null)
                  _brandInfoRow('Photography', _photographyStyle!),
              ],
            ),
          ),
        ],

        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(_error!, style: const TextStyle(color: kErrorColor)),
        ],
        const SizedBox(height: 24),
        ZupaButton(
          label: 'Confirm & Continue',
          onPressed: _isLoading ? null : _confirmAndSaveProfile,
          isLoading: _isLoading,
        ),
      ],
    );
  }

  Widget _brandInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: const TextStyle(
                    fontSize: 12,
                    color: kTextMuted,
                    fontWeight: FontWeight.w600)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 12))),
        ],
      ),
    );
  }

  // ─── Step 2: Services ───────────────────────────────────────────────────

  Widget _buildServicesStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your Services', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'These services were detected from your website. You can add, edit or remove them.',
          style: theme.textTheme.bodyMedium?.copyWith(color: kTextMuted),
        ),
        const SizedBox(height: 24),
        if (_services.isEmpty)
          Center(
            child: Text('No services detected.',
                style: theme.textTheme.bodyMedium?.copyWith(color: kTextMuted)),
          ),
        ...List.generate(_services.length, (i) {
          final svc = _services[i];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: kCardDark,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kBorderDark),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(svc['name'] ?? '',
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      if (svc['description']?.isNotEmpty == true) ...[
                        const SizedBox(height: 4),
                        Text(svc['description']!,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: kTextMuted),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ],
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () =>
                      setState(() => _services.removeAt(i)),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _showAddServiceDialog(),
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add Service'),
        ),
        const SizedBox(height: 24),
        ZupaButton(
          label: 'Continue to Personas',
          onPressed: _isLoading ? null : _saveServicesAndContinue,
          isLoading: _isLoading,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: _isLoading ? null : _saveServicesAndContinue,
            child: const Text('Skip'),
          ),
        ),
      ],
    );
  }

  void _showAddServiceDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            24, 24, 24, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add Service',
                style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 16),
            ZupaTextField(label: 'Name', controller: nameCtrl),
            const SizedBox(height: 12),
            ZupaTextField(
                label: 'Description', controller: descCtrl, maxLines: 2),
            const SizedBox(height: 16),
            ZupaButton(
              label: 'Add',
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                setState(() {
                  _services.add({
                    'name': nameCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                  });
                });
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ─── Step 3: Personas ───────────────────────────────────────────────────

  Widget _buildPersonasStep(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Target Personas', style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          'AI-generated personas based on your business. These help ZUPA write targeted content.',
          style: theme.textTheme.bodyMedium?.copyWith(color: kTextMuted),
        ),
        const SizedBox(height: 24),

        if (_isGeneratingPersonas)
          const Center(
            child: Column(
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Generating personas...'),
              ],
            ),
          ),

        if (!_isGeneratingPersonas && _generatedPersonas.isEmpty)
          Center(
            child: Column(
              children: [
                const Icon(Icons.people_outline, size: 48, color: kTextMuted),
                const SizedBox(height: 8),
                Text('No personas generated.',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: kTextMuted)),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _generatePersonas,
                  icon: const Icon(Icons.auto_awesome, size: 18),
                  label: const Text('Generate Personas'),
                ),
              ],
            ),
          ),

        if (!_isGeneratingPersonas && _generatedPersonas.isNotEmpty)
          ...List.generate(_generatedPersonas.length, (i) {
            final p = _generatedPersonas[i];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kCardDark,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kBorderDark),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (p.isPrimary)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: Icon(Icons.star,
                              size: 16, color: kWarningColor),
                        ),
                      Expanded(
                        child: Text(
                          p.name,
                          style: theme.textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  if (p.description != null) ...[
                    const SizedBox(height: 4),
                    Text(p.description!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: kTextMuted),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            );
          }),

        const SizedBox(height: 24),
        ZupaButton(
          label: 'Finish Setup',
          onPressed: _isLoading ? null : _finishOnboarding,
          isLoading: _isLoading,
        ),
      ],
    );
  }
}
