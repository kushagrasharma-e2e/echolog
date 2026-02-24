class AppNotificationGroup {
  const AppNotificationGroup({
    required this.appName,
    required this.packageName,
    required this.notifications,
    required this.latestTimestamp,
    required this.unreadCount,
  });

  final String appName;
  final String packageName;
  final List<Map<String, dynamic>> notifications;
  final int latestTimestamp;
  final int unreadCount;

  AppNotificationGroup copyWith({
    String? appName,
    String? packageName,
    List<Map<String, dynamic>>? notifications,
    int? latestTimestamp,
    int? unreadCount,
  }) {
    return AppNotificationGroup(
      appName: appName ?? this.appName,
      packageName: packageName ?? this.packageName,
      notifications: notifications ?? this.notifications,
      latestTimestamp: latestTimestamp ?? this.latestTimestamp,
      unreadCount: unreadCount ?? this.unreadCount,
    );
  }
}
