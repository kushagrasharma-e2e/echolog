import 'package:flutter/material.dart';

import '../../../app/app_palette.dart';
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
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    if (widget.groups.isEmpty) {
      _currentIndex = 0;
      _pageController = PageController();
      return;
    }
    final maxIndex = widget.groups.length - 1;
    if (widget.initialIndex < 0) {
      _currentIndex = 0;
    } else if (widget.initialIndex > maxIndex) {
      _currentIndex = maxIndex;
    } else {
      _currentIndex = widget.initialIndex;
    }
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String _previewTitle(Map<String, dynamic> notification) {
    final title = '${notification['title'] ?? ''}'.trim();
    return title.isEmpty ? '(No title)' : title;
  }

  String _previewText(Map<String, dynamic> notification) {
    final text = '${notification['text'] ?? ''}'.trim();
    return text.isEmpty ? 'No message preview' : text;
  }

  String _fullTimestamp(BuildContext context, int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
    final localizations = MaterialLocalizations.of(context);
    final datePart = localizations.formatMediumDate(date);
    final timePart = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );
    return '$datePart, $timePart';
  }

  String _timeOnly(BuildContext context, int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
    return TimeOfDay.fromDateTime(date).format(context);
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.groups.length) {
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

  Widget _appPage(BuildContext context, AppNotificationGroup group) {
    final sorted = _sortedNotifications(group);
    final latestTimestamp = sorted.isEmpty
        ? 0
        : sorted.first['timestamp'] as int;
    final oldestTimestamp = sorted.isEmpty
        ? 0
        : sorted.last['timestamp'] as int;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.packageName,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppPalette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      Chip(
                        avatar: const Icon(
                          Icons.inventory_2_outlined,
                          size: 16,
                        ),
                        label: Text('Count: ${sorted.length}'),
                      ),
                      if (latestTimestamp > 0)
                        Chip(
                          avatar: const Icon(Icons.bolt_rounded, size: 16),
                          label: Text(
                            'Latest: ${_fullTimestamp(context, latestTimestamp)}',
                          ),
                        ),
                      if (oldestTimestamp > 0)
                        Chip(
                          avatar: const Icon(Icons.history_rounded, size: 16),
                          label: Text(
                            'Oldest: ${_fullTimestamp(context, oldestTimestamp)}',
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
            itemCount: sorted.length,
            itemBuilder: (context, index) {
              final notification = sorted[index];
              final timestamp = notification['timestamp'] as int? ?? 0;
              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  title: Text(
                    _previewTitle(notification),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    _previewText(notification),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(
                    _timeOnly(context, timestamp),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  onTap: () {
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
    final themeController = widget.themeController;
    final isDarkMode =
        themeController?.isDarkMode ??
        Theme.of(context).brightness == Brightness.dark;

    if (widget.groups.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('App Notifications'),
          actions: [
            IconButton(
              onPressed: themeController?.toggleThemeMode,
              icon: Icon(
                isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              ),
              tooltip: isDarkMode
                  ? 'Switch to light mode'
                  : 'Switch to dark mode',
            ),
          ],
        ),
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

    final currentGroup = widget.groups[_currentIndex];
    final canGoPrevious = _currentIndex > 0;
    final canGoNext = _currentIndex < widget.groups.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(currentGroup.appName),
        actions: [
          IconButton(
            onPressed: themeController?.toggleThemeMode,
            icon: Icon(
              isDarkMode ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
            tooltip: isDarkMode
                ? 'Switch to light mode'
                : 'Switch to dark mode',
          ),
        ],
      ),
      body: FuturisticBackground(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.groups.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  return _appPage(context, widget.groups[index]);
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: canGoPrevious
                          ? () => _goTo(_currentIndex - 1)
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      label: const Text('Previous App'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: canGoNext
                          ? () => _goTo(_currentIndex + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                      label: const Text('Next App'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
