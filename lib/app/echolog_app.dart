import 'package:flutter/material.dart';

import '../features/notifications/screens/notification_list_screen.dart';
import 'app_theme.dart';
import 'theme_controller.dart';

class EchoLogApp extends StatefulWidget {
  const EchoLogApp({super.key});

  @override
  State<EchoLogApp> createState() => _EchoLogAppState();
}

class _EchoLogAppState extends State<EchoLogApp> {
  final AppThemeController _themeController = AppThemeController();

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _themeController,
      builder: (context, _) => MaterialApp(
        title: 'EchoLog',
        debugShowCheckedModeBanner: false,
        themeMode: _themeController.themeMode,
        theme: EchoLogTheme.lightTheme(),
        darkTheme: EchoLogTheme.darkTheme(),
        home: NotificationListScreen(themeController: _themeController),
      ),
    );
  }
}
