package com.example.notification_vault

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
        val isSystemApp = AppCaptureSettingsStore.isSystemApp(applicationContext, packageName)
        val shouldCapture =
            AppCaptureSettingsStore.isCaptureEnabled(
                context = applicationContext,
                packageName = packageName,
                isSystemApp = isSystemApp,
            )
        if (!shouldCapture) {
            Log.d("NotificationListener", "Capture disabled for package: $packageName")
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
        Log.d(
            "NotificationListener",
            "Extracted lengths key=${sbn.key} selected=${text.length} text=${
                extras.getCharSequence(Notification.EXTRA_TEXT)?.length ?: 0
            } bigText=${extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.length ?: 0}",
        )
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

    private fun extractText(extras: Bundle, notification: Notification): String {
        val candidates = mutableListOf<String>()
        candidates.addAll(extractMessagingStyleCandidates(extras))
        candidates += extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString().orEmpty()
        candidates += extras.getCharSequence(Notification.EXTRA_TEXT)?.toString().orEmpty()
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

    private fun extractMessagingStyleCandidates(extras: Bundle): List<String> {
        val allMessages = mutableListOf<String>()
        allMessages.addAll(extractTextsFromParcelableArray(extras, Notification.EXTRA_MESSAGES))
        allMessages.addAll(extractTextsFromParcelableArray(extras, Notification.EXTRA_HISTORIC_MESSAGES))

        if (allMessages.isEmpty()) {
            return emptyList()
        }

        val newest = allMessages.last()
        val joined = allMessages.joinToString(separator = "\n")
        return listOf(newest, joined)
    }

    private fun extractTextsFromParcelableArray(extras: Bundle, key: String): List<String> {
        val parcelables = extras.getParcelableArray(key) ?: return emptyList()
        return parcelables
            .mapNotNull { extractTextFromParcelable(it).takeIf(String::isNotBlank) }
    }

    private fun extractTextFromParcelable(parcelable: Parcelable?): String {
        val bundle = parcelable as? Bundle ?: return ""
        return bundle.getCharSequence("text")?.toString().orEmpty().trim()
    }

    private fun scoreCandidate(value: String): Int {
        var score = value.length
        if (value.contains('\n')) {
            score += 32
        }
        if (value.contains("...") || value.contains('…')) {
            score -= 120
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
