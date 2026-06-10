import 'dart:io';

import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'src/app.dart';
import 'src/core/browser_controller.dart';
import 'src/engine/cef/cef_web_engine_adapter.dart';
import 'src/engine/desktop/desktop_webview_window_adapter.dart';
import 'src/storage/app_database.dart';
import 'src/storage/bookmark_repository.dart';
import 'src/storage/history_repository.dart';
import 'src/storage/origin_permission_repository.dart';
import 'src/storage/settings_repository.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (runWebViewTitleBarWidget(args)) {
    return;
  }

  final database = await AppDatabase.open();
  final bookmarks = BookmarkRepository(database);
  final history = HistoryRepository(database);
  final settings = SettingsRepository(database);
  final originPermissions = OriginPermissionRepository(database);
  final engine =
      Platform.isMacOS ? CefWebEngineAdapter() : DesktopWebviewWindowAdapter();

  final controller = BrowserController(
    bookmarkRepository: bookmarks,
    historyRepository: history,
    originPermissionRepository: originPermissions,
    settingsRepository: settings,
    engineAdapter: engine,
  );

  await controller.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<BrowserController>.value(value: controller),
      ],
      child: const FubukiApp(),
    ),
  );
}
