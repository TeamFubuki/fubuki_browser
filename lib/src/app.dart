import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'core/browser_controller.dart';
import 'core/models/app_settings.dart';
import 'ui/screens/browser_screen.dart';
import 'ui/localization/app_localizations.dart';
import 'ui/theme/app_theme.dart';

class FubukiApp extends StatelessWidget {
  const FubukiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<BrowserController>(
      builder: (context, controller, _) {
        final settings = controller.settings ?? AppSettings.defaults();
        final brightness =
            WidgetsBinding.instance.platformDispatcher.platformBrightness;
        return MaterialApp(
          title: 'Fubuki Browser',
          debugShowCheckedModeBanner: false,
          locale: settings.localeMode.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: AppTheme.resolve(
            style: settings.themeStyle,
            fontFamily: settings.uiFontFamily,
            platformBrightness: brightness,
          ),
          home: const BrowserScreen(),
        );
      },
    );
  }
}
