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
