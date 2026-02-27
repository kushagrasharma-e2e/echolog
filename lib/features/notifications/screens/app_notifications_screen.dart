import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme_controller.dart';
import '../../../shared/widgets/futuristic_background.dart';
import '../models/app_notification_group.dart';
import 'notification_details_screen.dart';

class AppNotificationsScreen extends StatefulWidget {
  AppNotificationsScreen({
    super.key,
    List<AppNotificationGroup>? groups,
    int? initialIndex,
    String? appName,
    String? packageName,
    List<Map<String, dynamic>>? notifications,
    this.themeController,
  }) : groups =
           groups ??
           <AppNotificationGroup>[
             AppNotificationGroup(
               appName: (appName ?? '').trim().isEmpty
                   ? 'Unknown app'
                   : appName!,
               packageName: packageName ?? 'unknown.package',
               notifications: (notifications ?? [])
                   .map((item) => Map<String, dynamic>.from(item))
                   .toList(growable: false),
               latestTimestamp:
                   (notifications != null && notifications.isNotEmpty)
                   ? ((notifications.first['timestamp'] as int?) ?? 0)
                   : 0,
               unreadCount: (notifications ?? [])
                   .where((item) => item['isRead'] != true)
                   .length,
             ),
           ],
       initialIndex = initialIndex ?? 0;

  final List<AppNotificationGroup> groups;
  final int initialIndex;
  final AppThemeController? themeController;

  @override
  State<AppNotificationsScreen> createState() => _AppNotificationsScreenState();
}

class _AppNotificationsScreenState extends State<AppNotificationsScreen> {
  static const _platform = MethodChannel('echolog/settings');
  static const _eventChannel = EventChannel('echolog/notifications');

  late final PageController _pageController;
  late final List<AppNotificationGroup> _groups;
  late int _currentIndex;
  final Set<String> _selectedNotificationIds = <String>{};
  bool _isUpdatingReadState = false;
  bool _isDeletingAppNotifications = false;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _groups = widget.groups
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
        .toList(growable: true);

    _subscription = _eventChannel.receiveBroadcastStream().listen(
      _handleIncomingNotification,
      onError: (_) {},
      onDone: () {},
      cancelOnError: false,
    );

    if (_groups.isEmpty) {
      _currentIndex = 0;
      _pageController = PageController();
      return;
    }
    final maxIndex = _groups.length - 1;
    if (widget.initialIndex < 0) {
      _currentIndex = 0;
    } else if (widget.initialIndex > maxIndex) {
      _currentIndex = maxIndex;
    } else {
      _currentIndex = widget.initialIndex;
    }
    _pageController = PageController(initialPage: _currentIndex);
    for (var i = 0; i < _groups.length; i++) {
      _refreshGroupMetadata(i);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _pageController.dispose();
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

  String _packageName(Map<String, dynamic> notification) {
    final pkg = '${notification['package'] ?? ''}'.trim();
    return pkg.isEmpty ? 'unknown.package' : pkg;
  }

  String _appName(Map<String, dynamic> notification) {
    final app = '${notification['appName'] ?? ''}'.trim();
    if (app.isNotEmpty) return app;
    return 'Unknown app';
  }

  void _handleIncomingNotification(Object? event) {
    if (!mounted) return;
    final data = _normalizeNotification(event);
    final packageName = _packageName(data);
    final groupIndex = _groups.indexWhere(
      (group) => group.packageName == packageName,
    );

    if (groupIndex < 0) {
      if (_groups.isNotEmpty) {
        return;
      }
      setState(() {
        _groups.add(
          AppNotificationGroup(
            appName: _appName(data),
            packageName: packageName,
            notifications: <Map<String, dynamic>>[data],
            latestTimestamp: data['timestamp'] as int? ?? 0,
            unreadCount: data['isRead'] == true ? 0 : 1,
          ),
        );
        _currentIndex = 0;
      });
      return;
    }

    setState(() {
      final group = _groups[groupIndex];
      _groups[groupIndex] = group.copyWith(
        appName: group.appName == 'Unknown app'
            ? _appName(data)
            : group.appName,
        notifications: <Map<String, dynamic>>[
          Map<String, dynamic>.from(data),
          ...group.notifications.map((item) => Map<String, dynamic>.from(item)),
        ],
      );
      _refreshGroupMetadata(groupIndex);
    });
  }

  String _notificationId(Map<String, dynamic> notification) {
    final id = '${notification['id'] ?? ''}'.trim();
    if (id.isNotEmpty) return id;
    final fallback =
        '${notification['package'] ?? ''}|${notification['timestamp'] ?? 0}|${notification['title'] ?? ''}|${notification['text'] ?? ''}';
    notification['id'] = fallback;
    return fallback;
  }

  bool _isRead(Map<String, dynamic> notification) {
    return notification['isRead'] == true;
  }

  String _previewTitle(Map<String, dynamic> notification) {
    final title = '${notification['title'] ?? ''}'.trim();
    return title.isEmpty ? '(No title)' : title;
  }

  String _previewText(Map<String, dynamic> notification) {
    final text = '${notification['text'] ?? ''}'.trim();
    return text.isEmpty ? 'No message preview' : text;
  }

  String _timeOnly(BuildContext context, int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
    return TimeOfDay.fromDateTime(date).format(context);
  }

  String _shortDateTime(BuildContext context, int timestamp) {
    if (timestamp <= 0) return '-';
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
    final localizations = MaterialLocalizations.of(context);
    final datePart = localizations.formatShortDate(date);
    final timePart = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );
    return '$datePart $timePart';
  }

  void _goTo(int index) {
    if (index < 0 || index >= _groups.length) {
      return;
    }
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  List<Map<String, dynamic>> _sortedNotifications(AppNotificationGroup group) {
    final sorted = group.notifications
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
    sorted.sort(
      (a, b) => (b['timestamp'] as int).compareTo(a['timestamp'] as int),
    );
    return sorted;
  }

  int _latestTimestamp(List<Map<String, dynamic>> notifications) {
    if (notifications.isEmpty) return 0;
    var latest = 0;
    for (final item in notifications) {
      final ts = item['timestamp'] as int? ?? 0;
      if (ts > latest) {
        latest = ts;
      }
    }
    return latest;
  }

  int _unreadCount(List<Map<String, dynamic>> notifications) {
    var unread = 0;
    for (final item in notifications) {
      if (!_isRead(item)) {
        unread++;
      }
    }
    return unread;
  }

  void _refreshGroupMetadata(int groupIndex) {
    if (groupIndex < 0 || groupIndex >= _groups.length) {
      return;
    }
    final group = _groups[groupIndex];
    _groups[groupIndex] = group.copyWith(
      latestTimestamp: _latestTimestamp(group.notifications),
      unreadCount: _unreadCount(group.notifications),
    );
  }

  void _clearSelection() {
    if (_selectedNotificationIds.isEmpty) return;
    setState(() {
      _selectedNotificationIds.clear();
    });
  }

  void _toggleNotificationSelection(String notificationId) {
    setState(() {
      if (_selectedNotificationIds.contains(notificationId)) {
        _selectedNotificationIds.remove(notificationId);
      } else {
        _selectedNotificationIds.add(notificationId);
      }
    });
  }

  Future<void> _setNotificationsReadStatus(
    Iterable<String> notificationIds,
    bool isRead, {
    bool clearSelection = false,
  }) async {
    final ids = notificationIds
        .toSet()
        .where((id) => id.trim().isNotEmpty)
        .toList();
    if (ids.isEmpty || _isUpdatingReadState) return;

    setState(() => _isUpdatingReadState = true);
    try {
      await _platform.invokeMethod<int>(
        'setNotificationsReadStatus',
        <String, dynamic>{'notificationIds': ids, 'isRead': isRead},
      );
      if (!mounted) return;
      setState(() {
        for (final group in _groups) {
          for (final notification in group.notifications) {
            if (ids.contains(_notificationId(notification))) {
              notification['isRead'] = isRead;
            }
          }
        }
        for (var i = 0; i < _groups.length; i++) {
          _refreshGroupMetadata(i);
        }
        if (clearSelection) {
          _selectedNotificationIds.clear();
        }
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update read state: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingReadState = false);
      }
    }
  }

  Future<void> _setCurrentAppReadStatus(bool isRead) async {
    if (_groups.isEmpty ||
        _currentIndex < 0 ||
        _currentIndex >= _groups.length) {
      return;
    }
    final packageName = _groups[_currentIndex].packageName;
    if (packageName.trim().isEmpty || _isUpdatingReadState) return;

    setState(() => _isUpdatingReadState = true);
    try {
      await _platform.invokeMethod<int>('setAppsReadStatus', <String, dynamic>{
        'packageNames': <String>[packageName],
        'isRead': isRead,
      });
      if (!mounted) return;
      setState(() {
        for (final notification in _groups[_currentIndex].notifications) {
          notification['isRead'] = isRead;
        }
        _refreshGroupMetadata(_currentIndex);
        _selectedNotificationIds.clear();
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update app notifications: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isUpdatingReadState = false);
      }
    }
  }

  Future<void> _deleteCurrentAppNotifications() async {
    if (_isDeletingAppNotifications ||
        _groups.isEmpty ||
        _currentIndex < 0 ||
        _currentIndex >= _groups.length) {
      return;
    }

    final group = _groups[_currentIndex];
    final packageName = group.packageName.trim();
    final appName = group.appName.trim().isEmpty ? 'this app' : group.appName;
    if (packageName.isEmpty) {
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
        _groups.removeWhere((item) => item.packageName == packageName);
        _selectedNotificationIds.clear();
        if (_groups.isEmpty) {
          _currentIndex = 0;
        } else if (_currentIndex >= _groups.length) {
          _currentIndex = _groups.length - 1;
        }
      });

      if (_groups.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_pageController.hasClients || _groups.isEmpty) {
            return;
          }
          final safeIndex = _currentIndex.clamp(0, _groups.length - 1);
          _pageController.jumpToPage(safeIndex);
        });
      }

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

  Widget _selectionCard() {
    if (_selectedNotificationIds.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_selectedNotificationIds.length} selected',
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
                        : () => _setNotificationsReadStatus(
                            _selectedNotificationIds,
                            true,
                            clearSelection: true,
                          ),
                    icon: const Icon(Icons.mark_email_read_rounded),
                    label: const Text('Mark Read'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isUpdatingReadState
                        ? null
                        : () => _setNotificationsReadStatus(
                            _selectedNotificationIds,
                            false,
                            clearSelection: true,
                          ),
                    icon: const Icon(Icons.mark_email_unread_rounded),
                    label: const Text('Mark Unread'),
                  ),
                  TextButton(
                    onPressed: _isUpdatingReadState ? null : _clearSelection,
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

  Widget _statPill({
    required BuildContext context,
    required IconData icon,
    required String label,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: isDark
            ? Colors.black
            : Theme.of(context).colorScheme.surface.withValues(alpha: 0.75),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.7),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }

  Widget _compactStatsStrip(
    BuildContext context, {
    required AppNotificationGroup group,
    required int totalCount,
    required int unreadCount,
    required int readCount,
    required int latestTimestamp,
    required int oldestTimestamp,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      child: SizedBox(
        height: 34,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _statPill(
                context: context,
                icon: Icons.inventory_2_outlined,
                label: 'Total $totalCount',
              ),
              _statPill(
                context: context,
                icon: Icons.mark_email_unread_rounded,
                label: 'Unread $unreadCount',
              ),
              _statPill(
                context: context,
                icon: Icons.mark_email_read_rounded,
                label: 'Read $readCount',
              ),
              _statPill(
                context: context,
                icon: Icons.bolt_rounded,
                label: 'Latest ${_shortDateTime(context, latestTimestamp)}',
              ),
              _statPill(
                context: context,
                icon: Icons.history_rounded,
                label: 'Oldest ${_shortDateTime(context, oldestTimestamp)}',
              ),
              _statPill(
                context: context,
                icon: Icons.apps_rounded,
                label: group.packageName,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _appPage(BuildContext context, AppNotificationGroup group) {
    final sorted = _sortedNotifications(group);
    final isSelecting = _selectedNotificationIds.isNotEmpty;

    return Column(
      children: [
        _selectionCard(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
            itemCount: sorted.length,
            itemBuilder: (context, index) {
              final notification = sorted[index];
              final notificationId = _notificationId(notification);
              final isRead = _isRead(notification);
              final isSelected = _selectedNotificationIds.contains(
                notificationId,
              );
              final timestamp = notification['timestamp'] as int? ?? 0;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  leading: Icon(
                    isRead
                        ? Icons.mark_email_read_outlined
                        : Icons.mark_email_unread_rounded,
                    color: isRead
                        ? Theme.of(context).iconTheme.color
                        : Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(
                    _previewTitle(notification),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: isRead ? FontWeight.w500 : FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    _previewText(notification),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isRead
                          ? null
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  trailing: isSelecting
                      ? Checkbox(
                          value: isSelected,
                          onChanged: _isUpdatingReadState
                              ? null
                              : (_) => _toggleNotificationSelection(
                                  notificationId,
                                ),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _timeOnly(context, timestamp),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'read') {
                                  _setNotificationsReadStatus(<String>[
                                    notificationId,
                                  ], true);
                                } else if (value == 'unread') {
                                  _setNotificationsReadStatus(<String>[
                                    notificationId,
                                  ], false);
                                }
                              },
                              itemBuilder: (context) {
                                return <PopupMenuEntry<String>>[
                                  if (!isRead)
                                    const PopupMenuItem<String>(
                                      value: 'read',
                                      child: Text('Mark as read'),
                                    ),
                                  if (isRead)
                                    const PopupMenuItem<String>(
                                      value: 'unread',
                                      child: Text('Mark as unread'),
                                    ),
                                ];
                              },
                            ),
                          ],
                        ),
                  onTap: () {
                    if (isSelecting) {
                      _toggleNotificationSelection(notificationId);
                      return;
                    }
                    if (!isRead) {
                      _setNotificationsReadStatus(<String>[
                        notificationId,
                      ], true);
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => NotificationDetailsScreen(
                          notifications: sorted,
                          initialIndex: index,
                          appName: group.appName,
                          themeController: widget.themeController,
                        ),
                      ),
                    );
                  },
                  onLongPress: _isUpdatingReadState
                      ? null
                      : () => _toggleNotificationSelection(notificationId),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_groups.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('App Notifications')),
        body: const FuturisticBackground(
          child: Center(
            child: Card(
              margin: EdgeInsets.symmetric(horizontal: 20),
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text('No app notifications available.'),
              ),
            ),
          ),
        ),
      );
    }

    final currentGroup = _groups[_currentIndex];
    final canGoPrevious = _currentIndex > 0;
    final canGoNext = _currentIndex < _groups.length - 1;
    final currentGroupNotifications = _sortedNotifications(currentGroup);
    final totalCount = currentGroupNotifications.length;
    final unreadCount = _unreadCount(currentGroupNotifications);
    final readCount = totalCount - unreadCount;
    final latestTimestamp = totalCount > 0
        ? (currentGroupNotifications.first['timestamp'] as int? ?? 0)
        : 0;
    final oldestTimestamp = totalCount > 0
        ? (currentGroupNotifications.last['timestamp'] as int? ?? 0)
        : 0;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(currentGroup.appName),
            Text(
              '$unreadCount unread • $totalCount total',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: canGoPrevious ? () => _goTo(_currentIndex - 1) : null,
            icon: const Icon(Icons.chevron_left_rounded),
            tooltip: 'Previous app',
          ),
          IconButton(
            onPressed: canGoNext ? () => _goTo(_currentIndex + 1) : null,
            icon: const Icon(Icons.chevron_right_rounded),
            tooltip: 'Next app',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'mark_read') {
                _setCurrentAppReadStatus(true);
              } else if (value == 'mark_unread') {
                _setCurrentAppReadStatus(false);
              } else if (value == 'delete_app') {
                _deleteCurrentAppNotifications();
              }
            },
            itemBuilder: (context) {
              return <PopupMenuEntry<String>>[
                if (unreadCount > 0)
                  const PopupMenuItem<String>(
                    value: 'mark_read',
                    child: Text('Mark app as read'),
                  ),
                if (unreadCount < totalCount)
                  const PopupMenuItem<String>(
                    value: 'mark_unread',
                    child: Text('Mark app as unread'),
                  ),
                if (totalCount > 0)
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
                          style: TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                  ),
              ];
            },
          ),
        ],
      ),
      body: FuturisticBackground(
        child: Column(
          children: [
            _compactStatsStrip(
              context,
              group: currentGroup,
              totalCount: totalCount,
              unreadCount: unreadCount,
              readCount: readCount,
              latestTimestamp: latestTimestamp,
              oldestTimestamp: oldestTimestamp,
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _groups.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                    _selectedNotificationIds.clear();
                  });
                },
                itemBuilder: (context, index) {
                  return _appPage(context, _groups[index]);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
