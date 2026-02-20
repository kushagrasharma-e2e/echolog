import 'package:flutter/material.dart';

import '../features/notifications/screens/notification_list_screen.dart';
import 'app_theme.dart';
import 'theme_controller.dart';

class NotificationVaultApp extends StatefulWidget {
  const NotificationVaultApp({super.key});

  @override
  State<NotificationVaultApp> createState() => _NotificationVaultAppState();
}

class _NotificationVaultAppState extends State<NotificationVaultApp> {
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
        title: 'Notification Vault',
        debugShowCheckedModeBanner: false,
        themeMode: _themeController.themeMode,
        theme: NotificationVaultTheme.lightTheme(),
        darkTheme: NotificationVaultTheme.darkTheme(),
        home: NotificationListScreen(themeController: _themeController),
      ),
    );
  }
}
