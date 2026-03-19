import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/preferences_provider.dart';
import '../../services/api_service.dart';
import '../../widgets/common/error_snackbar.dart';
import '../../widgets/generate/platform_selector.dart';

class PreferencesScreen extends ConsumerStatefulWidget {
  const PreferencesScreen({super.key});

  @override
  ConsumerState<PreferencesScreen> createState() => _PreferencesScreenState();
}

class _PreferencesScreenState extends ConsumerState<PreferencesScreen> {
  List<Map<String, dynamic>> _tones = [];
  String? _selectedTone;
  List<String> _selectedPlatforms = [];
  bool _emailNotifications = true;
  bool _marketingEmails = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    // Load both in parallel, don't let either block the UI
    ref.read(preferencesProvider.notifier).load();
    try {
      final tones = await ApiService().getTones();
      if (mounted) setState(() => _tones = tones);
    } catch (_) {}
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final prefs = ref.read(preferencesProvider).preferences;
    if (prefs != null) {
      _selectedTone = prefs.defaultTone;
      _selectedPlatforms = List.from(prefs.defaultPlatforms);
      _emailNotifications = prefs.emailNotifications;
      _marketingEmails = prefs.marketingEmails;
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await ref.read(preferencesProvider.notifier).update({
        'default_tone': _selectedTone,
        'default_platforms': _selectedPlatforms,
        'email_notifications': _emailNotifications,
        'marketing_emails': _marketingEmails,
      });
      if (mounted) showSuccessSnackbar(context, 'Preferences saved');
    } catch (e) {
      if (mounted) showErrorSnackbar(context, e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prefsState = ref.watch(preferencesProvider);
    final themeMode = ref.watch(themeNotifierProvider);

    if (prefsState.error != null && prefsState.preferences == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Preferences')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(prefsState.error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    ref.read(preferencesProvider.notifier).load(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    // Sync from provider once preferences arrive
    final prefs = prefsState.preferences;
    if (prefs != null && _selectedPlatforms.isEmpty && prefs.defaultPlatforms.isNotEmpty) {
      _selectedPlatforms = List.from(prefs.defaultPlatforms);
      _selectedTone = prefs.defaultTone;
      _emailNotifications = prefs.emailNotifications;
      _marketingEmails = prefs.marketingEmails;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Preferences')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (prefsState.isLoading)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: LinearProgressIndicator(),
            ),
          // Appearance
          Text('Appearance', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          _ThemeSelector(
            currentMode: themeMode,
            onSelect: (mode) =>
                ref.read(themeNotifierProvider.notifier).setTheme(mode),
          ),

          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),

          // Default Tone
          Text('Default Tone', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Pre-selects a tone whenever you open the Generate screen.',
            style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String?>(
            initialValue: _selectedTone,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              hintText: 'No default tone',
            ),
            items: [
              const DropdownMenuItem<String?>(
                  value: null, child: Text('No default')),
              ..._tones.map((t) => DropdownMenuItem<String?>(
                    value: t['id'] as String,
                    child: Text(t['name'] as String? ?? t['id'] as String),
                  )),
            ],
            onChanged: (v) => setState(() => _selectedTone = v),
          ),

          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),

          // Default Platforms
          Text('Default Platforms', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            'Pre-selects platforms whenever you open the Generate screen.',
            style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: 12),
          PlatformSelector(
            selected: _selectedPlatforms,
            maxSelectable: 4,
            onToggle: (platform, isSelected) {
              setState(() {
                if (isSelected) {
                  _selectedPlatforms = [..._selectedPlatforms, platform];
                } else {
                  _selectedPlatforms =
                      _selectedPlatforms.where((p) => p != platform).toList();
                }
              });
            },
          ),

          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),

          // Notifications
          Text('Notifications', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _emailNotifications,
            onChanged: (v) => setState(() => _emailNotifications = v),
            title: const Text('Email Notifications'),
            subtitle: const Text('Generation summaries and account alerts'),
            contentPadding: EdgeInsets.zero,
          ),
          SwitchListTile(
            value: _marketingEmails,
            onChanged: (v) => setState(() => _marketingEmails = v),
            title: const Text('Marketing Emails'),
            subtitle: const Text('Tips, updates and new features'),
            contentPadding: EdgeInsets.zero,
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _save,
              child: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Save Preferences'),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _ThemeSelector extends StatelessWidget {
  final ThemeMode currentMode;
  final ValueChanged<ThemeMode> onSelect;

  const _ThemeSelector({required this.currentMode, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        _ThemeTile(
          label: 'Light',
          icon: Icons.light_mode_outlined,
          isSelected: currentMode == ThemeMode.light,
          onTap: () => onSelect(ThemeMode.light),
          theme: theme,
        ),
        const SizedBox(width: 8),
        _ThemeTile(
          label: 'Dark',
          icon: Icons.dark_mode_outlined,
          isSelected: currentMode == ThemeMode.dark,
          onTap: () => onSelect(ThemeMode.dark),
          theme: theme,
        ),
        const SizedBox(width: 8),
        _ThemeTile(
          label: 'System',
          icon: Icons.brightness_auto_outlined,
          isSelected: currentMode == ThemeMode.system,
          onTap: () => onSelect(ThemeMode.system),
          theme: theme,
        ),
      ],
    );
  }
}

class _ThemeTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;
  final ThemeData theme;

  const _ThemeTile({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? theme.colorScheme.primary.withValues(alpha: 0.15)
                : theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outline.withValues(alpha: 0.3),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  size: 20),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected
                      ? FontWeight.w600
                      : FontWeight.normal,
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
