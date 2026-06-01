import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/browser_controller.dart';
import 'core/models/app_settings.dart';
import 'ui/screens/browser_screen.dart';
import 'ui/theme/app_theme.dart';

class FubukiApp extends StatelessWidget {
  const FubukiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<BrowserController>(
      builder: (context, controller, _) {
        final settings = controller.settings ?? AppSettings.defaults();
        return MaterialApp(
          title: 'Fubuki Browser',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: settings.themeMode,
          home: const BrowserScreen(),
        );
      },
    );
  }
}
