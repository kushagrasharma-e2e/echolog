import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/app_palette.dart';
import '../../../app/theme_controller.dart';
import '../../../shared/widgets/futuristic_background.dart';

class NotificationCaptureSettingsScreen extends StatefulWidget {
  const NotificationCaptureSettingsScreen({
    super.key,
    required this.themeController,
  });

  final AppThemeController themeController;

  @override
  State<NotificationCaptureSettingsScreen> createState() =>
      _NotificationCaptureSettingsScreenState();
}

class _NotificationCaptureSettingsScreenState
    extends State<NotificationCaptureSettingsScreen> {
  static const _platform = MethodChannel('notification_vault/settings');

  bool _isLoading = true;
  String _query = '';
  final List<_CaptureApp> _apps = [];
  final Set<String> _savingPackages = <String>{};
  final Map<String, Uint8List?> _iconCache = {};
  final Set<String> _iconFetchInFlight = <String>{};

  @override
  void initState() {
    super.initState();
    _loadApps();
  }

  Future<void> _loadApps() async {
    setState(() => _isLoading = true);
    try {
      final raw = await _platform.invokeMethod<List<dynamic>>('getCaptureApps');
      final loaded = (raw ?? [])
          .map(_toCaptureApp)
          .whereType<_CaptureApp>()
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _apps
          ..clear()
          ..addAll(loaded);
      });
      for (final app in loaded) {
        _ensureAppIcon(app.packageName);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to load apps: $e')));
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  _CaptureApp? _toCaptureApp(dynamic item) {
    if (item is! Map) return null;
    final map = Map<String, dynamic>.from(item);
    final packageName = '${map['packageName'] ?? ''}'.trim();
    if (packageName.isEmpty) return null;
    final appName = '${map['appName'] ?? ''}'.trim();
    return _CaptureApp(
      packageName: packageName,
      appName: appName.isEmpty ? packageName : appName,
      isSystemApp: map['isSystemApp'] == true,
      isEnabled: map['isEnabled'] == true,
    );
  }

  Future<void> _toggleCapture(_CaptureApp app, bool value) async {
    if (_savingPackages.contains(app.packageName)) return;

    final appIndex = _apps.indexWhere(
      (item) => item.packageName == app.packageName,
    );
    if (appIndex < 0) return;

    setState(() {
      _savingPackages.add(app.packageName);
      _apps[appIndex] = app.copyWith(isEnabled: value);
    });

    try {
      await _platform.invokeMethod('setAppCaptureEnabled', <String, dynamic>{
        'packageName': app.packageName,
        'isEnabled': value,
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _apps[appIndex] = app;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update ${app.appName}: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _savingPackages.remove(app.packageName);
        });
      }
    }
  }

  List<_CaptureApp> _filteredApps() {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _apps;
    return _apps
        .where(
          (app) =>
              app.appName.toLowerCase().contains(q) ||
              app.packageName.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  Future<void> _ensureAppIcon(String packageName) async {
    if (packageName.isEmpty) return;
    if ((_iconCache[packageName]?.isNotEmpty ?? false)) return;
    if (_iconFetchInFlight.contains(packageName)) return;

    _iconFetchInFlight.add(packageName);
    try {
      final bytes = await _platform.invokeMethod<Uint8List>(
        'getAppIconBytes',
        <String, dynamic>{'packageName': packageName},
      );
      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        return;
      }
      setState(() {
        _iconCache[packageName] = bytes;
      });
    } catch (_) {
      // Fall back to initials if icon lookup fails.
    } finally {
      _iconFetchInFlight.remove(packageName);
    }
  }

  String _appInitial(String appName) {
    final trimmed = appName.trim();
    if (trimmed.isEmpty) return '?';
    return String.fromCharCode(trimmed.runes.first).toUpperCase();
  }

  Widget _appAvatar(_CaptureApp app) {
    final iconBytes = _iconCache[app.packageName];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasIcon = iconBytes != null && iconBytes.isNotEmpty;
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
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
                width: 28,
                height: 28,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
              ),
            )
          : Text(
              _appInitial(app.appName),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: Color(0xFF118DB8),
                letterSpacing: 0.6,
              ),
            ),
    );
  }

  Widget _summaryCard() {
    final enabledCount = _apps.where((app) => app.isEnabled).length;
    final disabledCount = _apps.length - enabledCount;
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Capture Filters',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'System apps default to disabled. Third-party apps default to enabled.',
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(Icons.apps_rounded, size: 16),
                  label: Text('Apps: ${_apps.length}'),
                ),
                Chip(
                  avatar: const Icon(Icons.check_circle_rounded, size: 16),
                  label: Text('Enabled: $enabledCount'),
                ),
                Chip(
                  avatar: const Icon(Icons.block_rounded, size: 16),
                  label: Text('Disabled: $disabledCount'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: TextField(
        onChanged: (value) => setState(() => _query = value),
        decoration: InputDecoration(
          hintText: 'Search by app name or package',
          prefixIcon: const Icon(Icons.search_rounded),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  onPressed: () => setState(() => _query = ''),
                  icon: const Icon(Icons.close_rounded),
                ),
        ),
      ),
    );
  }

  Widget _emptyState(String message) {
    return Center(
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 24),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredApps();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Capture Settings'),
        actions: [
          IconButton(
            onPressed: _loadApps,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh apps',
          ),
          IconButton(
            onPressed: widget.themeController.toggleThemeMode,
            icon: Icon(
              widget.themeController.isDarkMode
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
            ),
            tooltip: widget.themeController.isDarkMode
                ? 'Switch to light mode'
                : 'Switch to dark mode',
          ),
        ],
      ),
      body: FuturisticBackground(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  _summaryCard(),
                  _searchBar(),
                  Expanded(
                    child: filtered.isEmpty
                        ? _emptyState(
                            _apps.isEmpty
                                ? 'No installed apps found.'
                                : 'No apps match your search.',
                          )
                        : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final app = filtered[index];
                              final isSaving = _savingPackages.contains(
                                app.packageName,
                              );
                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 5,
                                ),
                                child: ListTile(
                                  leading: _appAvatar(app),
                                  title: Text(app.appName),
                                  subtitle: Text(
                                    '${app.isSystemApp ? 'System app' : 'Third-party app'} • ${app.packageName}',
                                    maxLines: 2,
                                  ),
                                  trailing: Switch(
                                    value: app.isEnabled,
                                    onChanged: isSaving
                                        ? null
                                        : (value) => _toggleCapture(app, value),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CaptureApp {
  const _CaptureApp({
    required this.packageName,
    required this.appName,
    required this.isSystemApp,
    required this.isEnabled,
  });

  final String packageName;
  final String appName;
  final bool isSystemApp;
  final bool isEnabled;

  _CaptureApp copyWith({bool? isEnabled}) {
    return _CaptureApp(
      packageName: packageName,
      appName: appName,
      isSystemApp: isSystemApp,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }
}
