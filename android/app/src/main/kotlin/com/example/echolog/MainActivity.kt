package com.example.echolog

import android.content.ComponentName
import android.content.ContentValues
import android.content.Intent
import android.content.pm.ResolveInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.Settings
import android.provider.MediaStore
import android.service.notification.NotificationListenerService
import android.util.Log
import java.io.File
import java.io.IOException
import java.io.ByteArrayOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "MainActivity"
        private const val SETTINGS_CHANNEL = "echolog/settings"
        private const val EVENT_CHANNEL = "echolog/notifications"

        @Volatile
        var eventSink: EventChannel.EventSink? = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SETTINGS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openNotificationAccess" -> {
                        openNotificationAccess()
                        result.success(null)
                    }

                    "isNotificationAccessEnabled" -> {
                        val enabled = isNotificationServiceEnabled()
                        if (enabled) {
                            requestNotificationListenerRebind()
                        }
                        result.success(enabled)
                    }

                    "isNotificationListenerConnected" -> {
                        result.success(NotificationListener.isConnected)
                    }

                    "requestNotificationListenerRebind" -> {
                        result.success(requestNotificationListenerRebind())
                    }

                    "openAutoStartSettings" -> {
                        openAutoStartSettings()
                        result.success(null)
                    }

                    "openBatteryOptimizationSettings" -> {
                        openBatteryOptimizationSettings()
                        result.success(null)
                    }

                    "getSavedNotifications" -> {
                        result.success(NotificationStore.load(this))
                    }

                    "clearSavedNotifications" -> {
                        NotificationStore.clear(this)
                        result.success(null)
                    }

                    "clearReadNotifications" -> {
                        val removed = NotificationStore.clearRead(this)
                        result.success(removed)
                    }

                    "deleteAppNotifications" -> {
                        val packageNames = parseStringList(call.argument<List<*>>("packageNames"))
                        if (packageNames.isEmpty()) {
                            result.error(
                                "invalid_args",
                                "packageNames is required",
                                null,
                            )
                        } else {
                            val removed =
                                NotificationStore.deleteByPackages(
                                    context = this,
                                    packageNames = packageNames,
                                )
                            result.success(removed)
                        }
                    }

                    "exportNotificationsCsv" -> {
                        val packageName = call.argument<String>("packageName")?.trim()?.ifBlank { null }
                        val startTimestamp = parseOptionalLong(call.argument<Any?>("startTimestamp"))
                        val endTimestamp = parseOptionalLong(call.argument<Any?>("endTimestamp"))
                        try {
                            val exportResult =
                                exportNotificationsCsv(
                                    packageName = packageName,
                                    startTimestamp = startTimestamp,
                                    endTimestamp = endTimestamp,
                                )
                            result.success(exportResult)
                        } catch (e: Exception) {
                            Log.e(TAG, "Failed to export notifications", e)
                            result.error(
                                "export_failed",
                                e.localizedMessage ?: "Failed to export notifications",
                                null,
                            )
                        }
                    }

                    "setNotificationsReadStatus" -> {
                        val notificationIds = parseStringList(call.argument<List<*>>("notificationIds"))
                        val isRead = call.argument<Boolean>("isRead")
                        if (notificationIds.isEmpty() || isRead == null) {
                            result.error(
                                "invalid_args",
                                "notificationIds and isRead are required",
                                null,
                            )
                        } else {
                            val updated =
                                NotificationStore.setNotificationsReadStatus(
                                    context = this,
                                    notificationIds = notificationIds,
                                    isRead = isRead,
                                )
                            result.success(updated)
                        }
                    }

                    "setAppsReadStatus" -> {
                        val packageNames = parseStringList(call.argument<List<*>>("packageNames"))
                        val isRead = call.argument<Boolean>("isRead")
                        if (packageNames.isEmpty() || isRead == null) {
                            result.error(
                                "invalid_args",
                                "packageNames and isRead are required",
                                null,
                            )
                        } else {
                            val updated =
                                NotificationStore.setPackagesReadStatus(
                                    context = this,
                                    packageNames = packageNames,
                                    isRead = isRead,
                                )
                            result.success(updated)
                        }
                    }

                    "getCaptureApps" -> {
                        result.success(getCaptureApps())
                    }

                    "setAppCaptureEnabled" -> {
                        val packageName = call.argument<String>("packageName")
                        val isEnabled = call.argument<Boolean>("isEnabled")
                        if (packageName.isNullOrBlank() || isEnabled == null) {
                            result.error(
                                "invalid_args",
                                "packageName and isEnabled are required",
                                null,
                            )
                        } else {
                            AppCaptureSettingsStore.setCaptureEnabled(this, packageName, isEnabled)
                            result.success(null)
                        }
                    }

                    "getAppIconBytes" -> {
                        val packageName = call.argument<String>("packageName")
                        if (packageName.isNullOrBlank()) {
                            result.success(null)
                        } else {
                            result.success(getAppIconBytes(packageName))
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(
                object : EventChannel.StreamHandler {
                    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                        debugLog("EventChannel onListen -> Flutter is listening")
                        eventSink = events
                        requestNotificationListenerRebind()
                    }

                    override fun onCancel(arguments: Any?) {
                        debugLog("EventChannel onCancel -> Flutter stopped listening")
                        eventSink = null
                    }
                },
            )
    }

    override fun onResume() {
        super.onResume()
        if (isNotificationServiceEnabled()) {
            requestNotificationListenerRebind()
        }
    }

    private fun openNotificationAccess() {
        try {
            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to open notification access settings", e)
        }
    }

    private fun isNotificationServiceEnabled(): Boolean {
        val listenerComponent = ComponentName(this, NotificationListener::class.java)
        val flat =
            Settings.Secure.getString(contentResolver, "enabled_notification_listeners")
                ?: return false
        val names = flat.split(":")
        for (name in names) {
            val cn = ComponentName.unflattenFromString(name)
            if (cn == listenerComponent) {
                debugLog("isNotificationServiceEnabled: true")
                return true
            }
        }
        debugLog("isNotificationServiceEnabled: false")
        return false
    }

    private fun requestNotificationListenerRebind(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            return false
        }
        return try {
            val component = ComponentName(this, NotificationListener::class.java)
            NotificationListenerService.requestRebind(component)
            debugLog("Requested notification listener rebind")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to request notification listener rebind", e)
            false
        }
    }

    private fun openAutoStartSettings() {
        val intents =
            listOf(
                Intent().setComponent(
                    ComponentName(
                        "com.miui.securitycenter",
                        "com.miui.permcenter.autostart.AutoStartManagementActivity",
                    ),
                ),
                Intent("miui.intent.action.OP_AUTO_START"),
                appDetailsIntent(),
            )
        startFirstResolvableIntent(intents)
    }

    private fun openBatteryOptimizationSettings() {
        val intents =
            listOf(
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS),
                appDetailsIntent(),
            )
        startFirstResolvableIntent(intents)
    }

    private fun appDetailsIntent(): Intent {
        return Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.fromParts("package", packageName, null)
        }
    }

    private fun startFirstResolvableIntent(intents: List<Intent>) {
        for (intent in intents) {
            val prepared = Intent(intent).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            if (prepared.resolveActivity(packageManager) == null) {
                continue
            }
            try {
                startActivity(prepared)
                return
            } catch (e: Exception) {
                Log.w(TAG, "Failed to open intent $prepared", e)
            }
        }
    }

    private fun getAppIconBytes(targetPackage: String): ByteArray? {
        return try {
            val iconDrawable = resolveAppIcon(targetPackage) ?: return null
            val bitmap = drawableToBitmap(iconDrawable) ?: return null
            ByteArrayOutputStream().use { stream ->
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
                stream.toByteArray()
            }
        } catch (e: Exception) {
            Log.w(TAG, "Failed to load app icon for $targetPackage", e)
            null
        }
    }

    private fun resolveAppIcon(targetPackage: String): Drawable? {
        val pm = packageManager
        try {
            return pm.getApplicationIcon(targetPackage)
        } catch (e: Exception) {
            debugLog("Application icon lookup failed", e)
        }

        try {
            val appInfo = pm.getApplicationInfo(targetPackage, PackageManager.GET_META_DATA)
            return appInfo.loadIcon(pm)
        } catch (e: Exception) {
            debugLog("ApplicationInfo icon lookup failed", e)
        }

        try {
            val launchIntent = pm.getLaunchIntentForPackage(targetPackage)
            val component = launchIntent?.component
            if (component != null) {
                return pm.getActivityIcon(component)
            }
        } catch (e: Exception) {
            debugLog("Launcher activity icon lookup failed", e)
        }
        return null
    }

    private fun drawableToBitmap(drawable: Drawable): Bitmap? {
        val targetSize = 128
        if (drawable is BitmapDrawable) {
            drawable.bitmap?.let { bitmap ->
                if (!bitmap.isRecycled) {
                    return Bitmap.createScaledBitmap(bitmap, targetSize, targetSize, true)
                }
            }
        }

        val width = if (drawable.intrinsicWidth > 0) drawable.intrinsicWidth else targetSize
        val height = if (drawable.intrinsicHeight > 0) drawable.intrinsicHeight else targetSize
        val bitmap =
            Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        return if (bitmap.width == targetSize && bitmap.height == targetSize) {
            bitmap
        } else {
            Bitmap.createScaledBitmap(bitmap, targetSize, targetSize, true)
        }
    }

    private fun getCaptureApps(): List<Map<String, Any>> {
        val pm = packageManager
        val launchIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val resolvedApps: List<ResolveInfo> = pm.queryIntentActivities(launchIntent, 0)
        val seen = linkedSetOf<String>()
        val apps = mutableListOf<Map<String, Any>>()

        fun addApp(packageName: String, appName: String, isSystemApp: Boolean) {
            val enabled =
                AppCaptureSettingsStore.isCaptureEnabled(
                    context = this,
                    packageName = packageName,
                    isSystemApp = isSystemApp,
                )
            apps +=
                mapOf(
                    "packageName" to packageName,
                    "appName" to appName,
                    "isSystemApp" to isSystemApp,
                    "isEnabled" to enabled,
                )
        }

        for (info in resolvedApps) {
            val activityInfo = info.activityInfo ?: continue
            val appInfo = activityInfo.applicationInfo ?: continue
            val packageName = appInfo.packageName ?: continue
            if (!seen.add(packageName)) {
                continue
            }
            val appName =
                info.loadLabel(pm)?.toString()?.trim().takeUnless { it.isNullOrBlank() }
                    ?: appInfo.loadLabel(pm)?.toString()?.trim().takeUnless { it.isNullOrBlank() }
                    ?: packageName
            val isSystemApp = AppCaptureSettingsStore.isSystemApp(appInfo)
            addApp(packageName = packageName, appName = appName, isSystemApp = isSystemApp)
        }

        val savedNotifications = NotificationStore.load(this)
        for (item in savedNotifications) {
            val packageName = (item["package"] as? String).orEmpty().trim()
            if (packageName.isBlank() || !seen.add(packageName)) {
                continue
            }
            val appName =
                (item["appName"] as? String).orEmpty().trim().ifBlank {
                    resolveAppName(packageName)
                }
            val isSystemApp = AppCaptureSettingsStore.isSystemApp(this, packageName)
            addApp(packageName = packageName, appName = appName, isSystemApp = isSystemApp)
        }

        apps.sortWith(
            compareBy<Map<String, Any>>(
                { (it["appName"] as? String).orEmpty().lowercase(Locale.getDefault()) },
                { (it["packageName"] as? String).orEmpty() },
            ),
        )
        return apps
    }

    private fun resolveAppName(targetPackage: String): String {
        return try {
            val pm = packageManager
            val info = pm.getApplicationInfo(targetPackage, 0)
            pm.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            targetPackage
        }
    }

    private fun parseStringList(items: List<*>?): List<String> {
        if (items.isNullOrEmpty()) {
            return emptyList()
        }
        return items
            .mapNotNull { it?.toString()?.trim() }
            .filter { it.isNotBlank() }
            .distinct()
    }

    private fun exportNotificationsCsv(
        packageName: String?,
        startTimestamp: Long?,
        endTimestamp: Long?,
    ): Map<String, Any> {
        val notifications =
            NotificationStore.load(this).filter { item ->
                val itemPackage = (item["package"] as? String).orEmpty()
                if (!packageName.isNullOrBlank() && itemPackage != packageName) {
                    return@filter false
                }

                val timestamp = parseTimestamp(item["timestamp"])
                if (startTimestamp != null && timestamp < startTimestamp) {
                    return@filter false
                }
                if (endTimestamp != null && timestamp > endTimestamp) {
                    return@filter false
                }
                true
            }

        if (notifications.isEmpty()) {
            return mapOf("exportedCount" to 0)
        }

        val fileName =
            "echolog_notifications_${
                SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())
            }.csv"
        val csv = buildNotificationsCsv(notifications)
        return writeCsvToDownloads(
            fileName = fileName,
            csv = csv,
            exportedCount = notifications.size,
        )
    }

    private fun buildNotificationsCsv(notifications: List<Map<String, Any>>): String {
        val formatter = SimpleDateFormat("yyyy-MM-dd HH:mm:ss", Locale.getDefault())
        val builder = StringBuilder()
        builder.append('\uFEFF')
        builder.append(
            "id,timestamp_ms,timestamp_local,app_name,package_name,title,text,is_read,is_ongoing,category\n",
        )
        for (item in notifications) {
            val timestamp = parseTimestamp(item["timestamp"])
            val row =
                listOf(
                    item["id"],
                    timestamp,
                    formatter.format(Date(timestamp)),
                    item["appName"],
                    item["package"],
                    item["title"],
                    item["text"],
                    parseBoolean(item["isRead"]),
                    parseBoolean(item["isOngoing"]),
                    item["category"],
                )
            builder.append(row.joinToString(",") { csvCell(it) })
            builder.append('\n')
        }
        return builder.toString()
    }

    private fun writeCsvToDownloads(
        fileName: String,
        csv: String,
        exportedCount: Int,
    ): Map<String, Any> {
        val bytes = csv.toByteArray(Charsets.UTF_8)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values =
                ContentValues().apply {
                    put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                    put(MediaStore.MediaColumns.MIME_TYPE, "text/csv")
                    put(MediaStore.MediaColumns.RELATIVE_PATH, "Download/EchoLog")
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
            val uri =
                contentResolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    ?: throw IOException("Could not create export file")
            try {
                contentResolver.openOutputStream(uri)?.use { output ->
                    output.write(bytes)
                } ?: throw IOException("Could not open export output stream")
                values.clear()
                values.put(MediaStore.Downloads.IS_PENDING, 0)
                contentResolver.update(uri, values, null, null)
                return mapOf(
                    "exportedCount" to exportedCount,
                    "fileName" to fileName,
                    "exportPath" to "Downloads/EchoLog/$fileName",
                    "uri" to uri.toString(),
                )
            } catch (e: Exception) {
                contentResolver.delete(uri, null, null)
                throw e
            }
        }

        val directory = getExternalFilesDir(Environment.DIRECTORY_DOWNLOADS) ?: filesDir
        if (!directory.exists()) {
            directory.mkdirs()
        }
        val file = File(directory, fileName)
        file.writeBytes(bytes)
        return mapOf(
            "exportedCount" to exportedCount,
            "fileName" to fileName,
            "exportPath" to file.absolutePath,
        )
    }

    private fun parseOptionalLong(value: Any?): Long? {
        return when (value) {
            is Number -> value.toLong()
            is String -> value.trim().toLongOrNull()
            else -> null
        }
    }

    private fun parseTimestamp(value: Any?): Long {
        return when (value) {
            is Number -> value.toLong()
            is String -> value.trim().toLongOrNull() ?: 0L
            else -> 0L
        }
    }

    private fun parseBoolean(value: Any?): Boolean {
        return when (value) {
            is Boolean -> value
            is Number -> value.toInt() != 0
            is String -> value.equals("true", ignoreCase = true)
            else -> false
        }
    }

    private fun csvCell(value: Any?): String {
        val text = value?.toString().orEmpty().replace("\"", "\"\"")
        return "\"$text\""
    }

    private fun debugLog(message: String, throwable: Throwable? = null) {
        if (!Log.isLoggable(TAG, Log.DEBUG)) {
            return
        }
        if (throwable == null) {
            Log.d(TAG, message)
        } else {
            Log.d(TAG, message, throwable)
        }
    }
}
