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
  final Set<String> _expandedApps = <String>{};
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
      setState(() {
        _notifications.clear();
        _expandedApps.clear();
      });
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

  void _openNotificationDetails(Map<String, dynamic> notification) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationDetailsScreen(
          notification: Map<String, dynamic>.from(notification),
          appName: _appName(notification),
          packageName: _packageName(notification),
        ),
      ),
    );
  }

  List<_AppNotificationGroup> _groupedNotifications() {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final notification in _notifications) {
      final packageName = _packageName(notification);
      grouped
          .putIfAbsent(packageName, () => <Map<String, dynamic>>[])
          .add(notification);
    }

    final groups = grouped.entries.map((entry) {
      final items = List<Map<String, dynamic>>.from(entry.value);
      items.sort(
        (a, b) => (b['timestamp'] as int).compareTo(a['timestamp'] as int),
      );
      final first = items.first;
      return _AppNotificationGroup(
        appName: _appName(first),
        packageName: entry.key,
        notifications: items,
        latestTimestamp: items.first['timestamp'] as int,
      );
    }).toList();

    groups.sort((a, b) => b.latestTimestamp.compareTo(a.latestTimestamp));
    return groups;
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
    final groups = _groupedNotifications();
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
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];
              final packageName = group.packageName;
              final appName = group.appName;
              final count = group.notifications.length;
              final isExpanded = _expandedApps.contains(packageName);

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: ExpansionTile(
                    key: PageStorageKey<String>('app-folder-$packageName'),
                    initiallyExpanded: isExpanded,
                    onExpansionChanged: (expanded) {
                      setState(() {
                        if (expanded) {
                          _expandedApps.add(packageName);
                        } else {
                          _expandedApps.remove(packageName);
                        }
                      });
                    },
                    leading: CircleAvatar(
                      radius: 20,
                      child: Text(_appInitial(appName)),
                    ),
                    title: Text(
                      appName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '$count notification${count == 1 ? '' : 's'}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    children: [
                      for (final n in group.notifications)
                        ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 2,
                          ),
                          onTap: () => _openNotificationDetails(n),
                          title: Text(
                            _previewTitle(n),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            _previewText(n),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Text(
                            _formattedTime(context, n['timestamp'] as int),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Row(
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

class _AppNotificationGroup {
  const _AppNotificationGroup({
    required this.appName,
    required this.packageName,
    required this.notifications,
    required this.latestTimestamp,
  });

  final String appName;
  final String packageName;
  final List<Map<String, dynamic>> notifications;
  final int latestTimestamp;
}

class NotificationDetailsScreen extends StatelessWidget {
  const NotificationDetailsScreen({
    super.key,
    required this.notification,
    required this.appName,
    required this.packageName,
  });

  final Map<String, dynamic> notification;
  final String appName;
  final String packageName;

  String _fullTimestamp(BuildContext context, int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
    final localizations = MaterialLocalizations.of(context);
    final datePart = localizations.formatMediumDate(date);
    final timePart = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );
    return '$datePart, $timePart';
  }

  Widget _section(BuildContext context, String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = '${notification['title'] ?? ''}'.trim();
    final text = '${notification['text'] ?? ''}'.trim();
    final timestamp = notification['timestamp'] as int? ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Notification Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(
            context,
            'App',
            Text(appName, style: Theme.of(context).textTheme.titleMedium),
          ),
          const SizedBox(height: 14),
          _section(
            context,
            'Package',
            SelectableText(
              packageName,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey.shade700),
            ),
          ),
          const SizedBox(height: 14),
          _section(
            context,
            'Received At',
            Text(
              _fullTimestamp(context, timestamp),
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 14),
          _section(
            context,
            'Title',
            SelectableText(
              title.isEmpty ? '(No title)' : title,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 14),
          _section(
            context,
            'Message',
            SelectableText(
              text.isEmpty ? 'No message preview' : text,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}
