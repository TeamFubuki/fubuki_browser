import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/browser_controller.dart';
import '../../core/models/app_settings.dart';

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
      backgroundColor: const Color(0xFFF2F7FB),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: const Color(0xFFF8FBFE),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFFD8E4EF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: Color(0xFF4C86C3), width: 1.4),
      ),
    );
  }
}

class _SettingsHero extends StatelessWidget {
  const _SettingsHero();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF0F2740), Color(0xFF33597E), Color(0xFF82B7E2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x260F2740),
            blurRadius: 28,
            offset: Offset(0, 16),
          ),
        ],
      ),
      child: const Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Browser preferences',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Core behavior lives here so the browsing surface stays focused.',
              style: TextStyle(
                color: Color(0xFFD7E8F8),
                fontSize: 15,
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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: const Color(0xFFD9E5F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120A1A2B),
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
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF17324A),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: const TextStyle(
                color: Color(0xFF5E7487),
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
