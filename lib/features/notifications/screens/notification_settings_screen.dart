import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_palette.dart';
import '../../../app/theme_controller.dart';
import '../../../shared/widgets/futuristic_background.dart';
import 'notification_capture_settings_screen.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({
    super.key,
    required this.themeController,
    required this.hasNotifications,
  });

  final AppThemeController themeController;
  final bool hasNotifications;

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  static const _platform = MethodChannel('echolog/settings');

  late bool _hasNotifications;
  bool _hasReadNotifications = false;
  bool _isClearing = false;
  bool _isClearingRead = false;

  @override
  void initState() {
    super.initState();
    _hasNotifications = widget.hasNotifications;
    _refreshNotificationFlags();
  }

  Future<void> _openCaptureSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationCaptureSettingsScreen(
          themeController: widget.themeController,
        ),
      ),
    );
  }

  Future<void> _clearSavedNotifications() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete captured notifications?'),
          content: const Text(
            'This will permanently clear all saved notifications in the vault.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() => _isClearing = true);
    try {
      await _platform.invokeMethod('clearSavedNotifications');
      if (!mounted) return;
      setState(() {
        _hasNotifications = false;
        _hasReadNotifications = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All notifications deleted.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete notifications: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isClearing = false);
      }
    }
  }

  Future<void> _refreshNotificationFlags() async {
    try {
      final raw = await _platform.invokeMethod<List<dynamic>>(
        'getSavedNotifications',
      );
      if (!mounted) return;
      final items = raw ?? const <dynamic>[];
      final hasNotifications = items.isNotEmpty;
      final hasRead = items.any((item) {
        if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          return map['isRead'] == true;
        }
        return false;
      });
      setState(() {
        _hasNotifications = hasNotifications;
        _hasReadNotifications = hasRead;
      });
    } catch (_) {
      // Keep existing flags when refresh fails.
    }
  }

  Future<void> _clearReadNotifications() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete read notifications?'),
          content: const Text(
            'This removes only notifications marked as read. Unread notifications will be kept.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete Read'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() => _isClearingRead = true);
    try {
      final removed =
          await _platform.invokeMethod<int>('clearReadNotifications') ?? 0;
      if (!mounted) return;
      await _refreshNotificationFlags();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            removed > 0
                ? 'Deleted $removed read notification${removed == 1 ? '' : 's'}.'
                : 'No read notifications to delete.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete read notifications: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isClearingRead = false);
      }
    }
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 2, 2, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _appearanceCard(bool isDarkMode) {
    return Card(
      child: SwitchListTile(
        value: isDarkMode,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        onChanged: (_) {
          widget.themeController.toggleThemeMode();
          setState(() {});
        },
        secondary: Icon(
          isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
        ),
        title: const Text('Dark mode'),
        subtitle: Text(
          isDarkMode
              ? 'Enabled for low-light viewing'
              : 'Disabled for bright viewing',
        ),
      ),
    );
  }

  Widget _captureCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: Theme.of(
                      context,
                    ).colorScheme.primary.withValues(alpha: 0.12),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.tune_rounded,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Notification toggles by app',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text('Choose which apps are allowed to store notifications.'),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _openCaptureSettings,
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Open App Notification Toggles'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dangerCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    color: AppPalette.warning.withValues(alpha: 0.18),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppPalette.warning,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Delete notifications',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _hasNotifications
                  ? 'Permanently removes everything captured in this vault.'
                  : 'No captured notifications available to delete.',
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: !_hasReadNotifications || _isClearingRead
                    ? null
                    : _clearReadNotifications,
                icon: const Icon(Icons.drafts_rounded),
                label: Text(
                  _isClearingRead
                      ? 'Deleting Read...'
                      : 'Delete Read Notifications',
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: !_hasNotifications || _isClearing
                    ? null
                    : _clearSavedNotifications,
                style: FilledButton.styleFrom(
                  backgroundColor: AppPalette.warning,
                  foregroundColor: Colors.black,
                ),
                icon: const Icon(Icons.delete_forever_rounded),
                label: Text(_isClearing ? 'Deleting...' : 'Delete All'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = widget.themeController.isDarkMode;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: FuturisticBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
            children: [
              _sectionTitle(
                'Appearance',
                'Adjust how the app looks while you browse notifications.',
              ),
              _appearanceCard(isDarkMode),
              const SizedBox(height: 16),
              _sectionTitle(
                'Capture Controls',
                'Manage app-wise notification capture permissions.',
              ),
              _captureCard(),
              const SizedBox(height: 16),
              _sectionTitle(
                'Danger Zone',
                'Use with care. This action cannot be undone.',
              ),
              _dangerCard(),
            ],
          ),
        ),
      ),
    );
  }
}
