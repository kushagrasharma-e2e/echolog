package com.example.notification_vault

import android.app.Notification
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

class NotificationListener : NotificationListenerService() {
    companion object {
        @Volatile
        var isConnected: Boolean = false
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onListenerConnected() {
        super.onListenerConnected()
        isConnected = true
        Log.d("NotificationListener", "Listener connected")
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        isConnected = false
        Log.d("NotificationListener", "Listener disconnected")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val packageName = sbn.packageName
        val appName = resolveAppName(packageName)
        val extras = sbn.notification.extras

        val title = listOf(
            extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty(),
            extras.getCharSequence(Notification.EXTRA_TITLE_BIG)?.toString()?.trim().orEmpty(),
            appName,
        ).firstOrNull { it.isNotBlank() } ?: appName
        val text = extractText(extras, sbn.notification)
        val timestamp = sbn.postTime
        if (shouldSkipNotification(sbn, text)) {
            Log.d("NotificationListener", "Skipped synthetic/group summary notification: ${sbn.key}")
            return
        }

        Log.d("NotificationListener", "Notification from $packageName: $title - $text")

        val data = mapOf<String, Any>(
            "package" to packageName,
            "appName" to appName,
            "title" to title,
            "text" to text,
            "timestamp" to timestamp,
            "notificationKey" to sbn.key,
        )

        val saved = NotificationStore.save(applicationContext, data)
        if (!saved) {
            return
        }

        // Ensure EventChannel calls run on the main thread.
        mainHandler.post {
            if (MainActivity.eventSink != null) {
                MainActivity.eventSink?.success(data)
                Log.d("NotificationListener", "Pushed notification to eventSink")
            } else {
                Log.d("NotificationListener", "eventSink is null; Flutter not listening")
            }
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        super.onNotificationRemoved(sbn)
        Log.d("NotificationListener", "Notification removed from ${sbn.packageName}")
    }

    private fun extractText(extras: android.os.Bundle, notification: Notification): String {
        val lines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
        if (!lines.isNullOrEmpty()) {
            val last = lines.lastOrNull()?.toString()?.trim()
            if (!last.isNullOrBlank()) {
                return last
            }
        }

        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
        if (!text.isNullOrBlank()) {
            return text
        }

        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
        if (!bigText.isNullOrBlank()) {
            return bigText
        }

        return notification.tickerText?.toString()?.trim().orEmpty()
    }

    private fun resolveAppName(packageName: String): String {
        return try {
            val pm: PackageManager = applicationContext.packageManager
            val info = pm.getApplicationInfo(packageName, 0)
            pm.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            packageName
        }
    }

    private fun shouldSkipNotification(sbn: StatusBarNotification, text: String): Boolean {
        val notification = sbn.notification
        val isGroupSummary = (notification.flags and Notification.FLAG_GROUP_SUMMARY) != 0
        if (isGroupSummary) {
            return true
        }

        val key = sbn.key.orEmpty()
        // OEMs can emit synthetic aggregate entries that mirror real notifications.
        if (key.contains("|g:")) {
            return true
        }

        // Defensive: skip empty synthetic rows.
        if (text.isBlank() && key.contains("Aggregate_", ignoreCase = true)) {
            return true
        }
        return false
    }
}
