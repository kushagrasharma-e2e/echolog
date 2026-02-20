import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const NotificationVaultApp());
}

class NotificationVaultApp extends StatelessWidget {
  const NotificationVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notification Vault',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const NotificationListScreen(),
    );
  }
}

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key});

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen>
    with WidgetsBindingObserver {
  static const _platform = MethodChannel('notification_vault/settings');
  bool _hasPermission = false;
  bool _isListenerConnected = false;
  bool _isLoading = true;
  static const _eventChannel = EventChannel('notification_vault/notifications');

  final List<Map<String, dynamic>> _notifications = [];
  StreamSubscription? _subscription;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermission();
      _loadSavedNotifications();
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermission();
    _loadSavedNotifications();

    // Subscribe to Android EventChannel with error handling.
    _subscription = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        debugPrint('EventChannel received: $event');
        final data = _normalizeNotification(event);
        setState(() {
          _isListenerConnected = true;
          _notifications.insert(0, data);
        });
      },
      onError: (error) {
        debugPrint('EventChannel error: $error');
      },
      onDone: () {
        debugPrint('EventChannel done');
      },
      cancelOnError: false,
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Map<String, dynamic> _normalizeNotification(Object? event) {
    final rawMap = event is Map ? event : <String, dynamic>{};
    final data = Map<String, dynamic>.from(rawMap);
    final ts = data['timestamp'];
    data['timestamp'] = ts is int
        ? ts
        : int.tryParse('$ts') ?? DateTime.now().millisecondsSinceEpoch;
    data['package'] = '${data['package'] ?? ''}';
    data['appName'] = '${data['appName'] ?? ''}';
    data['title'] = '${data['title'] ?? ''}';
    data['text'] = '${data['text'] ?? ''}';
    return data;
  }

  Future<void> _checkPermission() async {
    try {
      final bool enabled = await _platform.invokeMethod(
        'isNotificationAccessEnabled',
      );
      bool connected = false;
      if (enabled) {
        connected =
            await _platform.invokeMethod<bool>(
              'isNotificationListenerConnected',
            ) ??
            false;
      }
      debugPrint('Permission check result: $enabled');
      if (!mounted) return;
      setState(() {
        _hasPermission = enabled;
        _isListenerConnected = connected;
      });
    } catch (e) {
      debugPrint('Failed to check permission: $e');
    }
  }

  Future<void> _requestListenerRebind() async {
    try {
      await _platform.invokeMethod('requestNotificationListenerRebind');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await _checkPermission();
    } catch (e) {
      debugPrint('Failed to request listener rebind: $e');
    }
  }

  Future<void> _openAutoStartSettings() async {
    try {
      await _platform.invokeMethod('openAutoStartSettings');
    } catch (e) {
      debugPrint('Failed to open auto-start settings: $e');
    }
  }

  Future<void> _openBatteryOptimizationSettings() async {
    try {
      await _platform.invokeMethod('openBatteryOptimizationSettings');
    } catch (e) {
      debugPrint('Failed to open battery optimization settings: $e');
    }
  }

  Future<void> _loadSavedNotifications() async {
    try {
      final raw = await _platform.invokeMethod<List<dynamic>>(
        'getSavedNotifications',
      );
      final loaded = (raw ?? [])
          .map((item) => _normalizeNotification(item))
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _notifications
          ..clear()
          ..addAll(loaded);
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Failed to load notifications: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _clearSavedNotifications() async {
    try {
      await _platform.invokeMethod('clearSavedNotifications');
      if (!mounted) return;
      setState(_notifications.clear);
    } catch (e) {
      debugPrint('Failed to clear notifications: $e');
    }
  }

  String _appName(Map<String, dynamic> notification) {
    final app = '${notification['appName'] ?? ''}'.trim();
    final pkg = '${notification['package'] ?? ''}'.trim();
    if (app.isNotEmpty) return app;
    if (pkg.isNotEmpty) return pkg;
    return 'Unknown app';
  }

  String _packageName(Map<String, dynamic> notification) {
    final pkg = '${notification['package'] ?? ''}'.trim();
    return pkg.isEmpty ? 'unknown.package' : pkg;
  }

  String _previewTitle(Map<String, dynamic> notification) {
    final title = '${notification['title'] ?? ''}'.trim();
    return title.isEmpty ? '(No title)' : title;
  }

  String _previewText(Map<String, dynamic> notification) {
    final text = '${notification['text'] ?? ''}'.trim();
    return text.isEmpty ? 'No message preview' : text;
  }

  String _formattedTime(BuildContext context, int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
    return TimeOfDay.fromDateTime(date).format(context);
  }

  String _appInitial(String appName) {
    final trimmed = appName.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  Widget _listenerWarningCard() {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      color: Colors.amber.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Notification access is enabled, but listener is not connected yet.',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'On MIUI/HyperOS, enable Auto-start and allow unrestricted battery usage for this app.',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _openAutoStartSettings,
                  child: const Text('Open Auto-start'),
                ),
                OutlinedButton(
                  onPressed: _openBatteryOptimizationSettings,
                  child: const Text('Battery Settings'),
                ),
                FilledButton(
                  onPressed: _requestListenerRebind,
                  child: const Text('Retry Bind'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget notificationContent = _notifications.isEmpty
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.inbox, size: 64, color: Colors.grey),
                SizedBox(height: 12),
                Text(
                  'No notifications captured yet.\nSend a notification to test.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        : ListView.builder(
            itemCount: _notifications.length,
            itemBuilder: (context, index) {
              final n = _notifications[index];
              final appName = _appName(n);
              final packageName = _packageName(n);
              final title = _previewTitle(n);
              final text = _previewText(n);
              final timestamp = n['timestamp'] as int;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 22,
                        child: Text(_appInitial(appName)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    appName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formattedTime(context, timestamp),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              title,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              text,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(
                                  Icons.android,
                                  size: 14,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    packageName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(color: Colors.grey.shade700),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Vault'),
        actions: [
          IconButton(
            onPressed: _notifications.isEmpty ? null : _clearSavedNotifications,
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Clear all notifications',
          ),
        ],
      ),
      body: _hasPermission
          ? _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _isListenerConnected
                ? notificationContent
                : Column(
                    children: [
                      _listenerWarningCard(),
                      Expanded(child: notificationContent),
                    ],
                  )
          : Center(
              child: ElevatedButton(
                onPressed: () async {
                  await _platform.invokeMethod('openNotificationAccess');
                },
                child: const Text('Enable Notification Access'),
              ),
            ),
    );
  }
}
