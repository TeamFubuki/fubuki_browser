import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import '../../core/app_version.dart';
import '../localization/app_localizations.dart';

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  static const _appLicense = '''MIT License

Copyright (c) 2026

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.''';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isJapanese = l10n.isJapanese;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: Text(
          isJapanese ? 'クレジットとライセンス' : 'Credits & licenses',
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                _SectionCard(
                  title: AppVersion.appName,
                  description: isJapanese
                      ? 'Fubuki Browser の開発とオープンソースソフトウェアへの謝辞です。'
                      : 'Development credits and open-source acknowledgements '
                          'for Fubuki Browser.',
                  child: Row(
                    children: [
                      Image.asset(
                        'assets/branding/Fubuki Logo.png',
                        width: 44,
                        height: 44,
                        filterQuality: FilterQuality.medium,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${AppVersion.appName} '
                              'v${AppVersion.versionName}',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Copyright (c) 2026 · MIT License',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: isJapanese
                      ? 'アプリ本体のライセンス'
                      : 'Application license',
                  description: isJapanese
                      ? 'Fubuki Browser は MIT License で提供されています。'
                      : 'Fubuki Browser is distributed under the MIT License.',
                  child: FilledButton.tonalIcon(
                    onPressed: () => _showAppLicense(context, isJapanese),
                    icon: const Icon(Icons.article_outlined),
                    label: Text(
                      isJapanese ? 'MIT ライセンスを表示' : 'View MIT License',
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: isJapanese ? '謝辞' : 'Acknowledgements',
                  description: isJapanese
                      ? 'Fubuki Browser は、次のプロジェクトとコミュニティの成果を利用しています。'
                      : 'Fubuki Browser is made possible by the following '
                          'projects and communities.',
                  child: Column(
                    children: [
                      _AcknowledgementTile(
                        icon: Icons.code_rounded,
                        title: 'Flutter & Dart',
                        description: isJapanese
                            ? 'アプリの UI、フレームワーク、実行基盤を提供しています。'
                            : 'Provide the application UI, framework, and '
                                'runtime foundation.',
                      ),
                      if (Platform.isMacOS)
                        _AcknowledgementTile(
                          icon: Icons.language_rounded,
                          title: 'Chromium Embedded Framework',
                          description: isJapanese
                              ? 'macOS のブラウザエンジン連携に使用しています。'
                              : 'Used for the macOS browser-engine integration.',
                        ),
                      if (!Platform.isMacOS)
                        _AcknowledgementTile(
                          icon: Icons.web_asset_rounded,
                          title: 'desktop_webview_window',
                          description: isJapanese
                              ? 'Windows / Linux のネイティブ WebView 連携に使用しています。'
                              : 'Used for native WebView integration on Windows '
                                  'and Linux.',
                        ),
                      _AcknowledgementTile(
                        icon: Icons.storage_rounded,
                        title: 'SQLite / sqflite_common_ffi',
                        description: isJapanese
                            ? '設定、履歴、ブックマークなどのローカルデータ保存に使用しています。'
                            : 'Used for local storage of settings, history, '
                                'bookmarks, and more.',
                      ),
                      _AcknowledgementTile(
                        icon: Icons.extension_rounded,
                        title: isJapanese
                            ? 'その他の Dart パッケージ'
                            : 'Additional Dart packages',
                        description: isJapanese
                            ? 'intl、path、path_provider、provider、sqlite3_flutter_libs、uuid などを使用しています。'
                            : 'Includes intl, path, path_provider, provider, '
                                'sqlite3_flutter_libs, uuid, and more.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _SectionCard(
                  title: isJapanese
                      ? 'オープンソースライセンス'
                      : 'Open-source licenses',
                  description: isJapanese
                      ? 'Flutter に登録された依存ライブラリごとの著作権表示とライセンス全文を確認できます。'
                      : 'View copyright notices and full license texts for '
                          'dependencies registered with Flutter.',
                  child: FilledButton.icon(
                    onPressed: () {
                      showLicensePage(
                        context: context,
                        applicationName: AppVersion.appName,
                        applicationVersion: AppVersion.fullVersion,
                        applicationIcon: Image.asset(
                          'assets/branding/Fubuki Logo.png',
                          width: 40,
                          height: 40,
                        ),
                        applicationLegalese: 'Copyright (c) 2026',
                      );
                    },
                    icon: const Icon(Icons.menu_book_rounded),
                    label: Text(
                      isJapanese
                          ? '依存ライブラリのライセンスを開く'
                          : 'Open dependency licenses',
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

  Future<void> _showAppLicense(BuildContext context, bool isJapanese) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          isJapanese
              ? 'Fubuki Browser の MIT ライセンス'
              : 'Fubuki Browser MIT License',
        ),
        content: SizedBox(
          width: 620,
          child: SingleChildScrollView(
            child: SelectableText(
              _appLicense,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    height: 1.45,
                  ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(isJapanese ? '閉じる' : 'Close'),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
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
    return Material(
      color: colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
                height: 1.4,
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

class _AcknowledgementTile extends StatelessWidget {
  const _AcknowledgementTile({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
