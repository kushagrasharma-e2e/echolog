import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const NotificationVaultApp());
}

class AppPalette {
  static const Color backgroundTop = Color(0xFF03060A);
  static const Color backgroundBottom = Color(0xFF080C13);
  static const Color lightBackgroundTop = Color(0xFFEAF4FF);
  static const Color lightBackgroundBottom = Color(0xFFD7E8FF);
  static const Color surface = Color(0xFF0F1620);
  static const Color surfaceSoft = Color(0xFF131D2A);
  static const Color lightSurface = Color(0xFFF5FAFF);
  static const Color lightSurfaceSoft = Color(0xFFE8F1FC);
  static const Color stroke = Color(0xFF223246);
  static const Color lightStroke = Color(0xFFBDD1E6);
  static const Color textHigh = Color(0xFFE8F6FF);
  static const Color textMuted = Color(0xFF9FB2C9);
  static const Color accent = Color(0xFF29D8FF);
  static const Color accentAlt = Color(0xFF5DF7C2);
  static const Color warning = Color(0xFFFFCA57);
}

class NotificationVaultApp extends StatefulWidget {
  const NotificationVaultApp({super.key});

  @override
  State<NotificationVaultApp> createState() => _NotificationVaultAppState();
}

class _NotificationVaultAppState extends State<NotificationVaultApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _toggleThemeMode() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.dark
          ? ThemeMode.light
          : ThemeMode.dark;
    });
  }

  ThemeData _buildDarkTheme() {
    final base = ThemeData.dark(useMaterial3: true);

    return base.copyWith(
      colorScheme: const ColorScheme.dark(
        primary: AppPalette.accent,
        secondary: AppPalette.accentAlt,
        surface: AppPalette.surface,
        onSurface: AppPalette.textHigh,
        onPrimary: Color(0xFF00202A),
      ),
      scaffoldBackgroundColor: AppPalette.backgroundTop,
      textTheme: base.textTheme
          .apply(
            fontFamily: 'monospace',
            bodyColor: AppPalette.textHigh,
            displayColor: AppPalette.textHigh,
          )
          .copyWith(
            titleLarge: base.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
            titleMedium: base.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.45,
            ),
            bodyMedium: base.textTheme.bodyMedium?.copyWith(
              color: AppPalette.textMuted,
            ),
            labelLarge: base.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: AppPalette.textHigh,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.surface.withValues(alpha: 0.9),
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppPalette.stroke, width: 1),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppPalette.surfaceSoft,
        selectedColor: AppPalette.surfaceSoft,
        side: const BorderSide(color: AppPalette.stroke),
        labelStyle: const TextStyle(
          color: AppPalette.textHigh,
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppPalette.stroke,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(color: AppPalette.textMuted),
      listTileTheme: const ListTileThemeData(iconColor: AppPalette.textMuted),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: AppPalette.textHigh,
          backgroundColor: AppPalette.surfaceSoft,
          side: const BorderSide(color: AppPalette.stroke),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: const Color(0xFF001821),
          backgroundColor: AppPalette.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppPalette.textHigh,
          side: const BorderSide(color: AppPalette.stroke),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
    );
  }

  ThemeData _buildLightTheme() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      colorScheme: const ColorScheme.light(
        primary: Color(0xFF006D92),
        secondary: Color(0xFF0A8F70),
        surface: AppPalette.lightSurface,
        onSurface: Color(0xFF10263A),
      ),
      scaffoldBackgroundColor: AppPalette.lightBackgroundTop,
      textTheme: base.textTheme
          .apply(
            fontFamily: 'monospace',
            bodyColor: const Color(0xFF10263A),
            displayColor: const Color(0xFF10263A),
          )
          .copyWith(
            titleLarge: base.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
            titleMedium: base.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.45,
            ),
            bodyMedium: base.textTheme.bodyMedium?.copyWith(
              color: const Color(0xFF4A6580),
            ),
            labelLarge: base.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF10263A),
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: AppPalette.lightSurface.withValues(alpha: 0.92),
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppPalette.lightStroke, width: 1),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: AppPalette.lightSurfaceSoft,
        selectedColor: AppPalette.lightSurfaceSoft,
        side: const BorderSide(color: AppPalette.lightStroke),
        labelStyle: const TextStyle(
          color: Color(0xFF15344F),
          fontWeight: FontWeight.w600,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppPalette.lightStroke,
        thickness: 1,
      ),
      iconTheme: const IconThemeData(color: Color(0xFF4A6580)),
      listTileTheme: const ListTileThemeData(iconColor: Color(0xFF4A6580)),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: const Color(0xFF10263A),
          backgroundColor: AppPalette.lightSurfaceSoft,
          side: const BorderSide(color: AppPalette.lightStroke),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          foregroundColor: Colors.white,
          backgroundColor: const Color(0xFF007CA6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF10263A),
          side: const BorderSide(color: AppPalette.lightStroke),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notification Vault',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: _buildLightTheme(),
      darkTheme: _buildDarkTheme(),
      home: NotificationListScreen(
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleThemeMode: _toggleThemeMode,
      ),
    );
  }
}

class _FuturisticBackground extends StatelessWidget {
  const _FuturisticBackground({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final top = isDark
        ? AppPalette.backgroundTop
        : AppPalette.lightBackgroundTop;
    final bottom = isDark
        ? AppPalette.backgroundBottom
        : AppPalette.lightBackgroundBottom;
    final orbA = isDark ? AppPalette.accent : const Color(0xFF3BA8FF);
    final orbB = isDark ? AppPalette.accentAlt : const Color(0xFF7BD8B8);
    final overlayTop = isDark
        ? const Color(0x22000000)
        : const Color(0x44FFFFFF);
    final overlayBottom = isDark
        ? const Color(0x77000000)
        : const Color(0x11FFFFFF);

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [top, bottom],
            ),
          ),
        ),
        Positioned(
          top: -150,
          right: -110,
          child: _GlowOrb(size: 320, color: orbA),
        ),
        Positioned(
          top: 220,
          left: -100,
          child: _GlowOrb(size: 220, color: orbB),
        ),
        Positioned(
          bottom: -200,
          left: -120,
          child: _GlowOrb(size: 360, color: orbA),
        ),
        Positioned(
          bottom: -170,
          right: -110,
          child: _GlowOrb(size: 300, color: orbB),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [overlayTop, overlayBottom],
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withValues(alpha: 0.3), color.withValues(alpha: 0)],
          ),
        ),
      ),
    );
  }
}

class NotificationListScreen extends StatefulWidget {
  const NotificationListScreen({
    super.key,
    required this.isDarkMode,
    required this.onToggleThemeMode,
  });

  final bool isDarkMode;
  final VoidCallback onToggleThemeMode;

  @override
  State<NotificationListScreen> createState() => _NotificationListScreenState();
}

class _NotificationListScreenState extends State<NotificationListScreen>
    with WidgetsBindingObserver {
  static const _platform = MethodChannel('notification_vault/settings');
  static const _eventChannel = EventChannel('notification_vault/notifications');

  bool _hasPermission = false;
  bool _isListenerConnected = false;
  bool _isLoading = true;
  final List<Map<String, dynamic>> _notifications = [];
  final Map<String, Uint8List?> _appIconCache = {};
  final Set<String> _iconFetchInFlight = <String>{};
  final Map<String, DateTime> _iconLoadFailures = {};
  static const Duration _iconRetryDelay = Duration(seconds: 20);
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

    _subscription = _eventChannel.receiveBroadcastStream().listen(
      (event) {
        debugPrint('EventChannel received: $event');
        final data = _normalizeNotification(event);
        _ensureAppIcon(_packageName(data));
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
      for (final notification in loaded) {
        _ensureAppIcon(_packageName(notification));
      }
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
      });
    } catch (e) {
      debugPrint('Failed to clear notifications: $e');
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
      debugPrint('Failed to get app icon for $packageName: $e');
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

  void _openAppFolder(List<AppNotificationGroup> groups, int initialIndex) {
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
          ),
        )
        .toList(growable: false);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AppNotificationsScreen(
          groups: copiedGroups,
          initialIndex: initialIndex,
        ),
      ),
    );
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
      return AppNotificationGroup(
        appName: _appName(first),
        packageName: entry.key,
        notifications: items,
        latestTimestamp: items.first['timestamp'] as int,
      );
    }).toList();

    groups.sort((a, b) => b.latestTimestamp.compareTo(a.latestTimestamp));
    return groups;
  }

  Widget _appAvatar(String appName, String packageName) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconBytes = _appIconCache[packageName];
    final hasIcon = iconBytes != null && iconBytes.isNotEmpty;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF10303C), Color(0xFF0F1C30)]
              : const [Color(0xFFE8F3FF), Color(0xFFD8EAFE)],
        ),
        border: Border.all(
          color: isDark ? AppPalette.stroke : AppPalette.lightStroke,
        ),
      ),
      alignment: Alignment.center,
      child: hasIcon
          ? ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                iconBytes,
                width: 30,
                height: 30,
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
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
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
                    Expanded(
                      child: ListView.builder(
                        itemCount: groups.length,
                        itemBuilder: (context, index) {
                          final group = groups[index];
                          final appName = group.appName;
                          final packageName = group.packageName;
                          final count = group.notifications.length;
                          final latestTimestamp = group.latestTimestamp;

                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              leading: _appAvatar(appName, packageName),
                              title: Text(appName),
                              subtitle: Text(
                                '$count notification${count == 1 ? '' : 's'} • latest ${_formattedTime(context, latestTimestamp)}',
                                maxLines: 2,
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(999),
                                      color:
                                          Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? AppPalette.surfaceSoft
                                          : AppPalette.lightSurfaceSoft,
                                      border: Border.all(
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? AppPalette.stroke
                                            : AppPalette.lightStroke,
                                      ),
                                    ),
                                    child: Text(
                                      '$count',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.chevron_right_rounded),
                                ],
                              ),
                              onTap: () => _openAppFolder(groups, index),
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
            const Text('Notification Vault'),
          ],
        ),
        actions: [
          IconButton(
            onPressed: widget.onToggleThemeMode,
            icon: Icon(
              widget.isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            tooltip: widget.isDarkMode
                ? 'Switch to light mode'
                : 'Switch to dark mode',
          ),
          IconButton(
            onPressed: _notifications.isEmpty ? null : _clearSavedNotifications,
            icon: const Icon(Icons.delete_outline_rounded),
            tooltip: 'Clear all notifications',
          ),
        ],
      ),
      body: _FuturisticBackground(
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

class AppNotificationGroup {
  const AppNotificationGroup({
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

class AppNotificationsScreen extends StatefulWidget {
  AppNotificationsScreen({
    super.key,
    List<AppNotificationGroup>? groups,
    int? initialIndex,
    String? appName,
    String? packageName,
    List<Map<String, dynamic>>? notifications,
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
    if (widget.groups.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('App Notifications')),
        body: _FuturisticBackground(
          child: Center(
            child: Card(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              child: const Padding(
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
      appBar: AppBar(title: Text(currentGroup.appName)),
      body: _FuturisticBackground(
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

class NotificationDetailsScreen extends StatefulWidget {
  NotificationDetailsScreen({
    super.key,
    List<Map<String, dynamic>>? notifications,
    int? initialIndex,
    String? appName,
    Map<String, dynamic>? notification,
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

  @override
  void initState() {
    super.initState();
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
              avatar: const Icon(Icons.apps_rounded, size: 16),
              label: Text(widget.appName),
            ),
            Chip(
              avatar: const Icon(Icons.event_rounded, size: 16),
              label: Text(_fullTimestamp(context, timestamp)),
            ),
            Chip(
              avatar: const Icon(Icons.swap_horiz_rounded, size: 16),
              label: Text(
                '${_currentIndex + 1} of ${widget.notifications.length}',
              ),
            ),
          ],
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
    if (widget.notifications.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Notification Details')),
        body: _FuturisticBackground(
          child: Center(
            child: Card(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              child: const Padding(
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
      appBar: AppBar(title: const Text('Notification Details')),
      body: _FuturisticBackground(
        child: Column(
          children: [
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
                  const SizedBox(width: 10),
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
