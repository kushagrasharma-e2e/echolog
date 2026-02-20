import 'package:flutter/material.dart';

import '../../../app/theme_controller.dart';
import '../../../shared/widgets/futuristic_background.dart';

class NotificationDetailsScreen extends StatefulWidget {
  NotificationDetailsScreen({
    super.key,
    List<Map<String, dynamic>>? notifications,
    int? initialIndex,
    String? appName,
    Map<String, dynamic>? notification,
    this.themeController,
  }) : notifications =
           notifications ??
           (notification == null
               ? const []
               : <Map<String, dynamic>>[
                   Map<String, dynamic>.from(notification),
                 ]),
       initialIndex = initialIndex ?? 0,
       appName = _resolvedAppName(appName, notification);

  final List<Map<String, dynamic>> notifications;
  final int initialIndex;
  final String appName;
  final AppThemeController? themeController;

  static String _resolvedAppName(
    String? appName,
    Map<String, dynamic>? notification,
  ) {
    final named = (appName ?? '').trim();
    if (named.isNotEmpty) {
      return named;
    }
    final fromNotification = '${notification?['appName'] ?? ''}'.trim();
    if (fromNotification.isNotEmpty) {
      return fromNotification;
    }
    return 'Unknown app';
  }

  @override
  State<NotificationDetailsScreen> createState() =>
      _NotificationDetailsScreenState();
}

class _NotificationDetailsScreenState extends State<NotificationDetailsScreen> {
  late final PageController _pageController;
  late int _currentIndex;
  late final String _lockedAppName;

  @override
  void initState() {
    super.initState();
    final named = widget.appName.trim();
    _lockedAppName = named.isEmpty ? 'Unknown app' : named;
    if (widget.notifications.isEmpty) {
      _currentIndex = 0;
      _pageController = PageController();
      return;
    }
    final maxIndex = widget.notifications.length - 1;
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

  String _fullTimestamp(BuildContext context, int timestamp) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp).toLocal();
    final localizations = MaterialLocalizations.of(context);
    final datePart = localizations.formatFullDate(date);
    final timePart = localizations.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
    );
    return '$datePart, $timePart';
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.notifications.length) {
      return;
    }
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Widget _detailBlock(
    BuildContext context, {
    required IconData icon,
    required String label,
    required Widget child,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  size: 18,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }

  Widget _overviewCard(
    BuildContext context,
    Map<String, dynamic> notification,
  ) {
    final timestamp = notification['timestamp'] as int? ?? 0;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              avatar: const Icon(Icons.event_rounded, size: 16),
              label: Text(_fullTimestamp(context, timestamp)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _appNameBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                Icons.apps_rounded,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _lockedAppName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pageContent(BuildContext context, Map<String, dynamic> notification) {
    final title = '${notification['title'] ?? ''}'.trim();
    final text = '${notification['text'] ?? ''}'.trim();

    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      children: [
        _overviewCard(context, notification),
        _detailBlock(
          context,
          icon: Icons.title_rounded,
          label: 'Title',
          child: SelectableText(
            title.isEmpty ? '(No title)' : title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        _detailBlock(
          context,
          icon: Icons.message_rounded,
          label: 'Message',
          child: SelectableText(
            text.isEmpty ? 'No message preview' : text,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(height: 1.45),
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

    if (widget.notifications.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Notification Details'),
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
                child: Text('No notification details available.'),
              ),
            ),
          ),
        ),
      );
    }

    final canGoPrevious = _currentIndex > 0;
    final canGoNext = _currentIndex < widget.notifications.length - 1;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Details'),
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
            _appNameBar(context),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.notifications.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                  });
                },
                itemBuilder: (context, index) {
                  return _pageContent(context, widget.notifications[index]);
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
                      label: const Text('Previous'),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '${_currentIndex + 1} / ${widget.notifications.length}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: canGoNext
                          ? () => _goTo(_currentIndex + 1)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                      label: const Text('Next'),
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
