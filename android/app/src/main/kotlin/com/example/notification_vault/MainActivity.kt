package com.example.notification_vault

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.util.Log
import java.io.ByteArrayOutputStream
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val TAG = "MainActivity"
        private const val SETTINGS_CHANNEL = "notification_vault/settings"
        private const val EVENT_CHANNEL = "notification_vault/notifications"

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
                        Log.d(TAG, "EventChannel onListen -> Flutter is listening")
                        eventSink = events
                        requestNotificationListenerRebind()
                    }

                    override fun onCancel(arguments: Any?) {
                        Log.d(TAG, "EventChannel onCancel -> Flutter stopped listening")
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
                Log.d(TAG, "isNotificationServiceEnabled: true for $listenerComponent")
                return true
            }
        }
        Log.d(TAG, "isNotificationServiceEnabled: false for $listenerComponent")
        return false
    }

    private fun requestNotificationListenerRebind(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) {
            return false
        }
        return try {
            val component = ComponentName(this, NotificationListener::class.java)
            NotificationListenerService.requestRebind(component)
            Log.d(TAG, "Requested notification listener rebind for $component")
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
            Log.d(TAG, "Application icon lookup failed for $targetPackage", e)
        }

        try {
            val appInfo = pm.getApplicationInfo(targetPackage, PackageManager.GET_META_DATA)
            return appInfo.loadIcon(pm)
        } catch (e: Exception) {
            Log.d(TAG, "ApplicationInfo icon lookup failed for $targetPackage", e)
        }

        try {
            val launchIntent = pm.getLaunchIntentForPackage(targetPackage)
            val component = launchIntent?.component
            if (component != null) {
                return pm.getActivityIcon(component)
            }
        } catch (e: Exception) {
            Log.d(TAG, "Launcher activity icon lookup failed for $targetPackage", e)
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
}
