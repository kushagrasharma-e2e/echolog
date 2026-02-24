package com.example.echolog

import android.app.Notification
import android.content.pm.PackageManager
import android.os.Bundle
import android.os.Parcelable
import android.os.Handler
import android.os.Looper
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import android.util.Log

class NotificationListener : NotificationListenerService() {
    private data class MessagingMessage(
        val text: String,
        val sender: String,
        val timestamp: Long,
    )

    companion object {
        private const val TAG = "NotificationListener"

        @Volatile
        var isConnected: Boolean = false
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onListenerConnected() {
        super.onListenerConnected()
        isConnected = true
        debugLog("Listener connected")
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        isConnected = false
        debugLog("Listener disconnected")
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        val packageName = sbn.packageName
        val isSystemApp = AppCaptureSettingsStore.isSystemApp(applicationContext, packageName)
        val shouldCapture =
            AppCaptureSettingsStore.isCaptureEnabled(
                context = applicationContext,
                packageName = packageName,
                isSystemApp = isSystemApp,
            )
        if (!shouldCapture) {
            debugLog("Capture disabled for package")
            return
        }

        val appName = resolveAppName(packageName)
        val extras = sbn.notification.extras

        val title = listOf(
            extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim().orEmpty(),
            extras.getCharSequence(Notification.EXTRA_TITLE_BIG)?.toString()?.trim().orEmpty(),
            appName,
        ).firstOrNull { it.isNotBlank() } ?: appName
        val text = extractText(extras, sbn.notification)
        val timestamp = sbn.postTime
        val category = sbn.notification.category.orEmpty()
        val isOngoing =
            (sbn.notification.flags and Notification.FLAG_ONGOING_EVENT) != 0 ||
                (sbn.notification.flags and Notification.FLAG_FOREGROUND_SERVICE) != 0
        if (shouldSkipNotification(sbn, text)) {
            debugLog("Skipped synthetic/group summary notification")
            return
        }
        debugLog("Accepted notification from package")

        val data = mapOf<String, Any>(
            "package" to packageName,
            "appName" to appName,
            "title" to title,
            "text" to text,
            "timestamp" to timestamp,
            "notificationKey" to sbn.key,
            "isRead" to false,
            "isOngoing" to isOngoing,
            "category" to category,
        )

        val saved = NotificationStore.save(applicationContext, data) ?: return
        if (saved.isEmpty()) {
            return
        }

        // Ensure EventChannel calls run on the main thread.
        mainHandler.post {
            if (MainActivity.eventSink != null) {
                MainActivity.eventSink?.success(saved)
                debugLog("Pushed notification to event sink")
            } else {
                debugLog("Event sink is null; Flutter not listening")
            }
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification) {
        super.onNotificationRemoved(sbn)
        debugLog("Notification removed")
    }

    private fun debugLog(message: String) {
        if (Log.isLoggable(TAG, Log.DEBUG)) {
            Log.d(TAG, message)
        }
    }

    private fun extractText(extras: Bundle, notification: Notification): String {
        val messagingMessages = extractMessagingMessages(extras)
        if (messagingMessages.isNotEmpty()) {
            val latest = messagingMessages.maxByOrNull { it.timestamp }
                ?: messagingMessages.last()
            return if (latest.sender.isNotBlank()) {
                "${latest.sender}: ${latest.text}".trim()
            } else {
                latest.text
            }
        }

        val candidates = mutableListOf<String>()
        candidates += extras.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty()
        candidates += extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString().orEmpty()
        candidates += extras.getCharSequence(Notification.EXTRA_SUMMARY_TEXT)?.toString().orEmpty()
        candidates += extractJoinedTextLines(extras)
        candidates += notification.tickerText?.toString().orEmpty()

        return candidates
            .map { it.trim() }
            .filter { it.isNotBlank() }
            .maxByOrNull { scoreCandidate(it) }
            .orEmpty()
    }

    private fun extractJoinedTextLines(extras: Bundle): String {
        val lines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
        if (lines.isNullOrEmpty()) {
            return ""
        }
        return lines
            .mapNotNull { it?.toString()?.trim() }
            .filter { it.isNotBlank() }
            .joinToString(separator = "\n")
    }

    private fun extractMessagingMessages(extras: Bundle): List<MessagingMessage> {
        val messages = mutableListOf<MessagingMessage>()
        messages.addAll(extractMessagesFromParcelableArray(extras, Notification.EXTRA_MESSAGES))
        messages.addAll(extractMessagesFromParcelableArray(extras, Notification.EXTRA_HISTORIC_MESSAGES))
        if (messages.isEmpty()) {
            return emptyList()
        }
        return messages.sortedBy { it.timestamp }
    }

    private fun extractMessagesFromParcelableArray(
        extras: Bundle,
        key: String,
    ): List<MessagingMessage> {
        val parcelables = extras.getParcelableArray(key) ?: return emptyList()
        return parcelables.mapNotNull { extractMessageFromParcelable(it) }
    }

    private fun extractMessageFromParcelable(parcelable: Parcelable?): MessagingMessage? {
        val bundle = parcelable as? Bundle ?: return null
        val text = bundle.getCharSequence("text")?.toString().orEmpty().trim()
        if (text.isBlank()) {
            return null
        }
        val sender = bundle.getCharSequence("sender")?.toString().orEmpty().trim()
        val timestamp = bundle.getLong("time", 0L)
        return MessagingMessage(
            text = text,
            sender = sender,
            timestamp = if (timestamp > 0L) timestamp else System.currentTimeMillis(),
        )
    }

    private fun scoreCandidate(value: String): Int {
        var score = minOf(value.length, 140)
        if (value.contains('\n')) {
            score -= 24
        }
        if (value.contains("...") || value.contains('…')) {
            score -= 120
        }
        if (value.length > 200) {
            score -= 40
        }
        if (value.startsWith("android.app.Notification$")) {
            score -= 200
        }
        return score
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
