import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fubuki_browser/src/core/models/app_settings.dart';
import 'package:fubuki_browser/src/core/models/browser_download.dart';
import 'package:fubuki_browser/src/core/models/browser_tab.dart';
import 'package:fubuki_browser/src/ui/localization/app_localizations.dart';
import 'package:fubuki_browser/src/ui/widgets/browser_surface.dart';

void main() {
  group('BrowserSurface', () {
    testWidgets('shows the new tab page for blank tabs', (
      WidgetTester tester,
    ) async {
      final tab = BrowserTab.create();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              activeDownloads: const [],
              onSearch: (_) {},
              onReload: () {},
              onHome: () {},
              onRevealDownloadInFolder: (_) async => null,
              onDismissDownload: (_) {},
              history: const [],
              bookmarks: const [],
              engineViewBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Fubuki Start'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });

    testWidgets('shows a loading indicator for the active tab', (
      WidgetTester tester,
    ) async {
      final tab =
          BrowserTab.create(homepage: 'https://loading.example').copyWith(
        showNewTabPage: false,
        isLoading: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              activeDownloads: const [],
              onSearch: (_) {},
              onReload: () {},
              onHome: () {},
              onRevealDownloadInFolder: (_) async => null,
              onDismissDownload: (_) {},
              history: const [],
              bookmarks: const [],
              engineViewBuilder: (_) => const ColoredBox(
                color: Colors.white,
                child: SizedBox.expand(),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });

    testWidgets('shows an error panel for failed page loads', (
      WidgetTester tester,
    ) async {
      final tab =
          BrowserTab.create(homepage: 'https://failed.example').copyWith(
        showNewTabPage: false,
        errorText: 'Not Found',
        failedUrl: 'https://failed.example',
        errorCode: 404,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              activeDownloads: const [],
              onSearch: (_) {},
              onReload: () {},
              onHome: () {},
              onRevealDownloadInFolder: (_) async => null,
              onDismissDownload: (_) {},
              history: const [],
              bookmarks: const [],
              engineViewBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('The page could not be opened'), findsOneWidget);
      expect(find.text('Not Found'), findsOneWidget);
      expect(find.text('Error code 404'), findsOneWidget);
      expect(find.text('https://failed.example'), findsOneWidget);
    });

    testWidgets('wires the start page search field to onSearch', (
      WidgetTester tester,
    ) async {
      final tab = BrowserTab.create();
      String? submitted;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              activeDownloads: const [],
              onSearch: (value) {
                submitted = value;
              },
              onReload: () {},
              onHome: () {},
              onRevealDownloadInFolder: (_) async => null,
              onDismissDownload: (_) {},
              history: const [],
              bookmarks: const [],
              engineViewBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'fubuki browser');
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pump();

      expect(submitted, 'fubuki browser');
    });

    testWidgets('shows a download status card while a file is downloading', (
      WidgetTester tester,
    ) async {
      final tab =
          BrowserTab.create(homepage: 'https://download.example').copyWith(
        showNewTabPage: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              activeDownloads: const [
                BrowserDownload(
                  id: 1,
                  fileName: 'archive.zip',
                  status: BrowserDownloadStatus.inProgress,
                  progress: 0.5,
                  receivedBytes: 512,
                  totalBytes: 1024,
                ),
              ],
              onSearch: (_) {},
              onReload: () {},
              onHome: () {},
              onRevealDownloadInFolder: (_) async => null,
              onDismissDownload: (_) {},
              history: const [],
              bookmarks: const [],
              engineViewBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );

      expect(find.text('Downloading'), findsOneWidget);
      expect(find.text('archive.zip'), findsOneWidget);
      expect(find.text('512 B / 1.0 KB'), findsOneWidget);
      expect(find.byIcon(Icons.downloading_rounded), findsOneWidget);
    });

    testWidgets(
        'shows an unsupported message when reveal in folder is unavailable', (
      WidgetTester tester,
    ) async {
      final tab =
          BrowserTab.create(homepage: 'https://download.example').copyWith(
        showNewTabPage: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BrowserSurface(
              tabs: [tab],
              activeTabId: tab.id,
              settings: AppSettings.defaults(),
              activeDownloads: const [
                BrowserDownload(
                  id: 2,
                  fileName: 'archive.zip',
                  status: BrowserDownloadStatus.completed,
                  fullPath: '/tmp/archive.zip',
                ),
              ],
              canRevealDownloadInFolder: false,
              onSearch: (_) {},
              onReload: () {},
              onHome: () {},
              onRevealDownloadInFolder: (_) async => null,
              onDismissDownload: (_) {},
              history: const [],
              bookmarks: const [],
              engineViewBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );

      expect(
        find.text(
          AppLocalizations(const Locale('en')).downloadOpenFolderUnsupported,
        ),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.folder_open_rounded), findsNothing);
    });
  });
}
