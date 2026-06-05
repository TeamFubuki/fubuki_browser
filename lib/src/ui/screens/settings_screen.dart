import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../../core/models/app_settings.dart';
import 'version_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _homepageController;

  @override
  void initState() {
    super.initState();
    final settings =
        context.read<BrowserController>().settings ?? AppSettings.defaults();
    _homepageController = TextEditingController(text: settings.homepage);
  }

  @override
  void dispose() {
    _homepageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<BrowserController>();
    final settings = controller.settings ?? AppSettings.defaults();

    if (_homepageController.text != settings.homepage) {
      _homepageController.value = TextEditingValue(
        text: settings.homepage,
        selection: TextSelection.collapsed(offset: settings.homepage.length),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                const _SettingsHero(),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: 'Browsing',
                  description:
                      'Choose how searches resolve and where a fresh session begins.',
                  child: Column(
                    children: [
                      DropdownButtonFormField<SearchEngine>(
                        initialValue: settings.searchEngine,
                        borderRadius: BorderRadius.circular(18),
                        decoration: _fieldDecoration('Default search engine'),
                        items: SearchEngine.values
                            .map(
                              (engine) => DropdownMenuItem(
                                value: engine,
                                child: Text(engine.label),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value == null) {
                            return;
                          }
                          controller.updateSettings(
                            settings.copyWith(searchEngine: value),
                          );
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _homepageController,
                        decoration: _fieldDecoration('Homepage URL'),
                        onFieldSubmitted: (value) {
                          controller.updateSettings(
                            settings.copyWith(homepage: value.trim()),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerRight,
                        child: FilledButton(
                          onPressed: () {
                            controller.updateSettings(
                              settings.copyWith(
                                homepage: _homepageController.text.trim(),
                              ),
                            );
                          },
                          child: const Text('Save homepage'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: 'Appearance',
                  description:
                      'Keep the UI readable under bright and dark environments.',
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.brightness_auto_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode_rounded),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode_rounded),
                      ),
                    ],
                    selected: {settings.themeMode},
                    onSelectionChanged: (selection) {
                      controller.updateSettings(
                        settings.copyWith(themeMode: selection.first),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: 'Data',
                  description:
                      'Reset local browsing records without affecting saved bookmarks.',
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final shouldDelete = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Clear history?'),
                            content: const Text(
                              'This removes all stored browsing history from the app.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () {
                                  Navigator.of(context).pop(false);
                                },
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () {
                                  Navigator.of(context).pop(true);
                                },
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                        );
                        if (shouldDelete != true || !context.mounted) {
                          return;
                        }
                        final messenger = ScaffoldMessenger.of(context);
                        await controller.clearHistory();
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Browsing history cleared.'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.delete_sweep_rounded),
                      label: const Text('Clear history'),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                _SettingsCard(
                  title: 'Version',
                  description:
                      'Check the current app version, runtime details, and active configuration.',
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const VersionScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.info_outline_rounded),
                      label: const Text('Open version screen'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    final colorScheme = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.38),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.4),
      ),
    );
  }
}

class _SettingsHero extends StatelessWidget {
  const _SettingsHero();

  static const String _blackLogoAsset =
      'assets/branding/Fubuki Browser Black.png';
  static const String _whiteLogoAsset =
      'assets/branding/Fubuki Browser White.png';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final brightness = theme.brightness;
    final logoAsset =
        brightness == Brightness.dark ? _whiteLogoAsset : _blackLogoAsset;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Image.asset(
              logoAsset,
              height: 30,
              alignment: Alignment.centerLeft,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 18),
            Text(
              'Browser preferences',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Core behavior lives here so the browsing surface stays focused.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.title,
    required this.description,
    required this.child,
  });

  final String title;
  final String description;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}
