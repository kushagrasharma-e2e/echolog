import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_palette.dart';
import '../../../app/theme_controller.dart';
import '../../../shared/widgets/futuristic_background.dart';
import '../models/app_notification_group.dart';
import 'app_notifications_screen.dart';
import 'notification_settings_screen.dart';

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({super.key, required this.themeController});

  final AppThemeController themeController;

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen>
    with WidgetsBindingObserver {
  static const _platform = MethodChannel('echolog/settings');
  static const _eventChannel = EventChannel('echolog/notifications');

  bool _hasPermission = false;
  bool _isListenerConnected = false;
  bool _isLoading = true;
  bool _isUpdatingReadState = false;
  bool _isDeletingAppNotifications = false;
  final List<Map<String, dynamic>> _notifications = [];
  final Map<String, Uint8List?> _appIconCache = {};
  final Set<String> _iconFetchInFlight = <String>{};
  final Map<String, DateTime> _iconLoadFailures = {};
  final Set<String> _selectedAppPackages = <String>{};
  static const Duration _iconRetryDelay = Duration(seconds: 20);
  static const Duration _listenerPollInterval = Duration(seconds: 2);
  StreamSubscription? _subscription;
  Timer? _listenerPollTimer;
  bool _isCheckingPermission = false;

  void _debugLog(String message) {
    if (kDebugMode) {
      debugPrint(message);
    }
  }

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

    _subscription = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        _debugLog('EventChannel received notification event');
        final data = _normalizeNotification(event);
        _ensureAppIcon(_packageName(data));
        setState(() {
          _isListenerConnected = true;
          _notifications.insert(0, data);
        });
      },
      onError: (error) {
        _debugLog('EventChannel error: $error');
        if (!mounted) return;
        setState(() {
          _isListenerConnected = false;
        });
        _syncListenerPolling(
          hasPermission: _hasPermission,
          isListenerConnected: _isListenerConnected,
        );
      },
      onDone: () {
        _debugLog('EventChannel stream closed');
        if (!mounted) return;
        setState(() {
          _isListenerConnected = false;
        });
        _syncListenerPolling(
          hasPermission: _hasPermission,
          isListenerConnected: _isListenerConnected,
        );
      },
      cancelOnError: false,
    );
  }

  @override
  void dispose() {
    _listenerPollTimer?.cancel();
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
    data['isRead'] = data['isRead'] == true;
    final id = '${data['id'] ?? ''}'.trim();
    if (id.isEmpty) {
      data['id'] =
          '${data['package'] ?? ''}|${data['timestamp'] ?? 0}|${data['title'] ?? ''}|${data['text'] ?? ''}';
    } else {
      data['id'] = id;
    }
    return data;
  }

  bool _isRead(Map<String, dynamic> notification) {
    return notification['isRead'] == true;
  }

  void _syncListenerPolling({
    required bool hasPermission,
    required bool isListenerConnected,
  }) {
    final shouldPoll = hasPermission && !isListenerConnected;
    if (!shouldPoll) {
      _listenerPollTimer?.cancel();
      _listenerPollTimer = null;
      return;
    }
    _listenerPollTimer ??= Timer.periodic(_listenerPollInterval, (_) {
      _checkPermission();
    });
  }

  Future<void> _checkPermission() async {
    if (_isCheckingPermission) {
      return;
    }
    _isCheckingPermission = true;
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
      if (!mounted) return;
      setState(() {
        _hasPermission = enabled;
        _isListenerConnected = connected;
      });
      _syncListenerPolling(
        hasPermission: enabled,
        isListenerConnected: connected,
      );
    } catch (e) {
      _debugLog('Failed to check permission: $e');
    } finally {
      _isCheckingPermission = false;
    }
  }

  Future<void> _requestListenerRebind() async {
    try {
      await _platform.invokeMethod('requestNotificationListenerRebind');
      for (var i = 0; i < 12; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        await _checkPermission();
        if (!mounted) return;
        if (_isListenerConnected) {
          return;
        }
      }
      if (!mounted) return;
      if (_hasPermission && !_isListenerConnected) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Listener is still reconnecting. Keep app open for a few seconds and send a test notification.',
            ),
          ),
        );
      }
    } catch (e) {
      _debugLog('Failed to request listener rebind: $e');
    }
  }

  Future<void> _openAutoStartSettings() async {
    try {
      await _platform.invokeMethod('openAutoStartSettings');
    } catch (e) {
      _debugLog('Failed to open auto-start settings: $e');
    }
  }

  Future<void> _openBatteryOptimizationSettings() async {
    try {
      await _platform.invokeMethod('openBatteryOptimizationSettings');
    } catch (e) {
      _debugLog('Failed to open battery optimization settings: $e');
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
        _selectedAppPackages.clear();
        _isLoading = false;
      });
      for (final notification in loaded) {
        _ensureAppIcon(_packageName(notification));
      }
    } catch (e) {
      _debugLog('Failed to load notifications: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _setAppsReadStatus(
    Set<String> packageNames,
    bool isRead, {
    bool clearSelection = false,
  }) async {
    if (packageNames.isEmpty || _isUpdatingReadState) {
      return;
    }

    setState(() => _isUpdatingReadState = true);
    try {
      await _platform.invokeMethod<int>('setAppsReadStatus', <String, dynamic>{
        'packageNames': packageNames.toList(growable: false),
        'isRead': isRead,
      });
      if (!mounted) return;
      setState(() {
        for (final notification in _notifications) {
          if (packageNames.contains(_packageName(notification))) {
            notification['isRead'] = isRead;
          }
        }
        if (clearSelection) {
          _selectedAppPackages.clear();
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update app read state: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingReadState = false);
      }
    }
  }

  Future<void> _deleteNotificationsForApp({
    required String packageName,
    required String appName,
  }) async {
    if (_isDeletingAppNotifications || packageName.trim().isEmpty) {
      return;
    }

    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete app notifications?'),
        content: Text(
          'Delete all captured notifications for $appName? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (shouldDelete != true) {
      return;
    }

    setState(() => _isDeletingAppNotifications = true);
    try {
      final removed =
          await _platform.invokeMethod<int>(
            'deleteAppNotifications',
            <String, dynamic>{
              'packageNames': <String>[packageName],
            },
          ) ??
          0;
      if (!mounted) return;
      setState(() {
        _notifications.removeWhere(
          (item) => _packageName(item) == packageName,
        );
        _selectedAppPackages.remove(packageName);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            removed > 0
                ? 'Deleted $removed notification${removed == 1 ? '' : 's'} for $appName.'
                : 'No notifications found for $appName.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete app notifications: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isDeletingAppNotifications = false);
      }
    }
  }

  String _appName(Map<String, dynamic> notification) {
    final app = '${notification['appName'] ?? ''}'.trim();
    if (app.isNotEmpty) return app;
    return 'Unknown app';
  }

  String _packageName(Map<String, dynamic> notification) {
    final pkg = '${notification['package'] ?? ''}'.trim();
    return pkg.isEmpty ? 'unknown.package' : pkg;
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

  Future<void> _ensureAppIcon(String packageName) async {
    if (packageName.isEmpty) return;
    if ((_appIconCache[packageName]?.isNotEmpty ?? false)) return;
    if (_iconFetchInFlight.contains(packageName)) return;
    final failedAt = _iconLoadFailures[packageName];
    if (failedAt != null &&
        DateTime.now().difference(failedAt) < _iconRetryDelay) {
      return;
    }

    _iconFetchInFlight.add(packageName);
    try {
      final bytes = await _platform.invokeMethod<Uint8List>(
        'getAppIconBytes',
        <String, dynamic>{'packageName': packageName},
      );
      if (!mounted) return;
      setState(() {
        if (bytes != null && bytes.isNotEmpty) {
          _appIconCache[packageName] = bytes;
          _iconLoadFailures.remove(packageName);
        } else {
          _iconLoadFailures[packageName] = DateTime.now();
        }
      });
    } catch (e) {
      _debugLog('Failed to get app icon for $packageName: $e');
      if (!mounted) return;
      setState(() {
        _iconLoadFailures[packageName] = DateTime.now();
      });
    } finally {
      _iconFetchInFlight.remove(packageName);
    }
  }

  void _primeIconLoads(List<AppNotificationGroup> groups) {
    for (final group in groups) {
      _ensureAppIcon(group.packageName);
    }
  }

  Future<void> _openAppFolder(
    List<AppNotificationGroup> groups,
    int initialIndex,
  ) async {
    if (groups.isEmpty) {
      return;
    }
    final copiedGroups = groups
        .map(
          (group) => AppNotificationGroup(
            appName: group.appName,
            packageName: group.packageName,
            notifications: group.notifications
                .map((item) => Map<String, dynamic>.from(item))
                .toList(growable: false),
            latestTimestamp: group.latestTimestamp,
            unreadCount: group.unreadCount,
          ),
        )
        .toList(growable: false);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AppNotificationsScreen(
          groups: copiedGroups,
          initialIndex: initialIndex,
          themeController: widget.themeController,
        ),
      ),
    );
    if (!mounted) return;
    _loadSavedNotifications();
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => NotificationSettingsScreen(
          themeController: widget.themeController,
          hasNotifications: _notifications.isNotEmpty,
        ),
      ),
    );
    if (!mounted) return;
    _loadSavedNotifications();
  }

  List<AppNotificationGroup> _groupedNotifications() {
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
      final unreadCount = items.where((item) => !_isRead(item)).length;
      return AppNotificationGroup(
        appName: _appName(first),
        packageName: entry.key,
        notifications: items,
        latestTimestamp: items.first['timestamp'] as int,
        unreadCount: unreadCount,
      );
    }).toList();

    groups.sort((a, b) => b.latestTimestamp.compareTo(a.latestTimestamp));
    return groups;
  }

  void _toggleAppSelection(String packageName) {
    setState(() {
      if (_selectedAppPackages.contains(packageName)) {
        _selectedAppPackages.remove(packageName);
      } else {
        _selectedAppPackages.add(packageName);
      }
    });
  }

  void _clearAppSelection() {
    if (_selectedAppPackages.isEmpty) return;
    setState(() {
      _selectedAppPackages.clear();
    });
  }

  Widget _appAvatar(String appName, String packageName) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconBytes = _appIconCache[packageName];
    final hasIcon = iconBytes != null && iconBytes.isNotEmpty;
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Colors.black, Colors.black]
              : const [Color(0xFFE8F3FF), Color(0xFFD8EAFE)],
        ),
        border: Border.all(
          color: isDark ? AppPalette.stroke : AppPalette.lightStroke,
        ),
      ),
      alignment: Alignment.center,
      child: hasIcon
          ? ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: Image.memory(
                iconBytes,
                width: 26,
                height: 26,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              ),
            )
          : Text(
              _appInitial(appName),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF118DB8),
                letterSpacing: 0.8,
              ),
            ),
    );
  }

  Widget _overviewCard(List<AppNotificationGroup> groups) {
    final unread = _notifications.where((item) => !_isRead(item)).length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              avatar: const Icon(Icons.apps_rounded, size: 16),
              label: Text('Apps: ${groups.length}'),
            ),
            Chip(
              avatar: const Icon(Icons.notifications_active, size: 16),
              label: Text('Captured: ${_notifications.length}'),
            ),
            Chip(
              avatar: const Icon(Icons.mark_email_unread_rounded, size: 16),
              label: Text('Unread: $unread'),
            ),
            Chip(
              avatar: Icon(
                _isListenerConnected
                    ? Icons.link_rounded
                    : Icons.link_off_rounded,
                size: 16,
              ),
              label: Text(
                _isListenerConnected ? 'Listener: Active' : 'Listener: Idle',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _appBulkActionsCard() {
    if (_selectedAppPackages.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_selectedAppPackages.length} apps selected',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _isUpdatingReadState
                        ? null
                        : () => _setAppsReadStatus(
                            _selectedAppPackages.toSet(),
                            true,
                            clearSelection: true,
                          ),
                    icon: const Icon(Icons.done_all_rounded),
                    label: const Text('Mark Selected Read'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isUpdatingReadState
                        ? null
                        : () => _setAppsReadStatus(
                            _selectedAppPackages.toSet(),
                            false,
                            clearSelection: true,
                          ),
                    icon: const Icon(Icons.mark_email_unread_rounded),
                    label: const Text('Mark Selected Unread'),
                  ),
                  TextButton(
                    onPressed: _isUpdatingReadState ? null : _clearAppSelection,
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _listenerWarningCard() {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppPalette.warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Listener access is granted, but service is not connected.',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppPalette.warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'On MIUI/HyperOS, enable Auto-start and set battery mode to unrestricted for this app.',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _openAutoStartSettings,
                  child: const Text('Auto-start'),
                ),
                OutlinedButton(
                  onPressed: _openBatteryOptimizationSettings,
                  child: const Text('Battery'),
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

  Widget _noNotificationsState() {
    return Center(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.space_dashboard_rounded,
                size: 56,
                color: AppPalette.accent,
              ),
              SizedBox(height: 10),
              Text(
                'No notifications captured yet.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              SizedBox(height: 6),
              Text(
                'Send any notification to this device and it will appear here.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _permissionState() {
    return Center(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 18),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 52,
                color: AppPalette.accent,
              ),
              const SizedBox(height: 10),
              Text(
                'Grant notification access',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              const Text(
                'Enable access to start capturing notifications into your vault.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () async {
                  await _platform.invokeMethod('openNotificationAccess');
                },
                icon: const Icon(Icons.settings_suggest_rounded),
                label: const Text('Open Access Settings'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groupedNotifications();
    _primeIconLoads(groups);
    final isSelectingApps = _selectedAppPackages.isNotEmpty;

    final Widget content = _hasPermission
        ? _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _notifications.isEmpty
              ? _noNotificationsState()
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                      child: _overviewCard(groups),
                    ),
                    _appBulkActionsCard(),
                    Expanded(
                      child: ListView.builder(
                        itemCount: groups.length,
                        itemBuilder: (context, index) {
                          final group = groups[index];
                          final appName = group.appName;
                          final packageName = group.packageName;
                          final count = group.notifications.length;
                          final latestTimestamp = group.latestTimestamp;
                          final unreadCount = group.unreadCount;
                          final isSelected = _selectedAppPackages.contains(
                            packageName,
                          );

                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: ListTile(
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              leading: _appAvatar(appName, packageName),
                              title: Text(
                                appName,
                                style: TextStyle(
                                  fontWeight: unreadCount > 0
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                              ),
                              subtitle: Text(
                                '$count notification${count == 1 ? '' : 's'} • $unreadCount unread • latest ${_formattedTime(context, latestTimestamp)}',
                                maxLines: 2,
                              ),
                              trailing: isSelectingApps
                                  ? Checkbox(
                                      value: isSelected,
                                      onChanged: _isUpdatingReadState
                                          ? null
                                          : (_) => _toggleAppSelection(
                                              packageName,
                                            ),
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            color:
                                                Theme.of(context).brightness ==
                                                    Brightness.dark
                                                ? AppPalette.surfaceSoft
                                                : AppPalette.lightSurfaceSoft,
                                            border: Border.all(
                                              color:
                                                  Theme.of(
                                                        context,
                                                      ).brightness ==
                                                      Brightness.dark
                                                  ? AppPalette.stroke
                                                  : AppPalette.lightStroke,
                                            ),
                                          ),
                                          child: Text(
                                            unreadCount > 0
                                                ? '$unreadCount unread'
                                                : '$count total',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                            ),
                                          ),
                                        ),
                                        PopupMenuButton<String>(
                                          onSelected: (value) {
                                            if (value == 'read') {
                                              _setAppsReadStatus(<String>{
                                                packageName,
                                              }, true);
                                            } else if (value == 'unread') {
                                              _setAppsReadStatus(<String>{
                                                packageName,
                                              }, false);
                                            } else if (value == 'bulk_select') {
                                              _toggleAppSelection(packageName);
                                            } else if (value == 'delete_app') {
                                              _deleteNotificationsForApp(
                                                packageName: packageName,
                                                appName: appName,
                                              );
                                            }
                                          },
                                          itemBuilder: (context) {
                                            return <PopupMenuEntry<String>>[
                                              if (unreadCount > 0)
                                                const PopupMenuItem<String>(
                                                  value: 'read',
                                                  child: Text(
                                                    'Mark app as read',
                                                  ),
                                                ),
                                              if (unreadCount < count)
                                                const PopupMenuItem<String>(
                                                  value: 'unread',
                                                  child: Text(
                                                    'Mark app as unread',
                                                  ),
                                                ),
                                              const PopupMenuItem<String>(
                                                value: 'bulk_select',
                                                child: Text(
                                                  'Select for bulk actions',
                                                ),
                                              ),
                                              const PopupMenuItem<String>(
                                                value: 'delete_app',
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      Icons.delete_outline_rounded,
                                                      color: Colors.red,
                                                    ),
                                                    SizedBox(width: 8),
                                                    Text(
                                                      'Delete all for this app',
                                                      style: TextStyle(
                                                        color: Colors.red,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ];
                                          },
                                        ),
                                      ],
                                    ),
                              onTap: () {
                                if (isSelectingApps) {
                                  _toggleAppSelection(packageName);
                                  return;
                                }
                                _openAppFolder(groups, index);
                              },
                              onLongPress: _isUpdatingReadState
                                  ? null
                                  : () => _toggleAppSelection(packageName),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                )
        : _permissionState();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(
              Icons.hub_rounded,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(width: 8),
            const Text('EchoLog'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Settings',
          ),
        ],
      ),
      body: FuturisticBackground(
        child: _hasPermission && !_isLoading && !_isListenerConnected
            ? Column(
                children: [
                  _listenerWarningCard(),
                  Expanded(child: content),
                ],
              )
            : content,
      ),
    );
  }
}
