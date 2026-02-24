package com.example.echolog

import android.content.Context
import android.util.Log
import java.util.UUID
import kotlin.math.abs
import org.json.JSONArray
import org.json.JSONObject

object NotificationStore {
    private const val PREFS_NAME = "echolog_prefs"
    private const val KEY_NOTIFICATIONS = "notifications"
    private const val MAX_NOTIFICATIONS = 500
    private const val DUPLICATE_SCAN_LIMIT = 80
    private const val DEFAULT_CONTENT_WINDOW_MS = 12_000L
    private const val SAME_KEY_CONTENT_WINDOW_MS = 120_000L
    private const val HIGH_FREQUENCY_CONTENT_WINDOW_MS = 600_000L
    private const val CUMULATIVE_CONTENT_WINDOW_MS = 180_000L
    private const val TAG = "NotificationStore"

    fun save(context: Context, data: Map<String, Any>): Map<String, Any>? {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val current = readArray(prefs.getString(KEY_NOTIFICATIONS, null))
            val normalized = normalizeIncoming(data)
            if (isDuplicate(current, normalized)) {
                debugLog("Skipped duplicate notification")
                return null
            }

            val updated = JSONArray()
            updated.put(normalized)

            var count = 1
            for (i in 0 until current.length()) {
                if (count >= MAX_NOTIFICATIONS) {
                    break
                }
                updated.put(current.getJSONObject(i))
                count++
            }

            prefs.edit().putString(KEY_NOTIFICATIONS, updated.toString()).apply()
            return toNotificationMap(normalized)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to save notification", e)
            return null
        }
    }

    fun load(context: Context): List<Map<String, Any>> {
        val result = mutableListOf<Map<String, Any>>()
        var shouldRewrite = false
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val array = readArray(prefs.getString(KEY_NOTIFICATIONS, null))
            val deduped = JSONArray()

            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                if (obj.optString("id", "").isBlank()) {
                    obj.put(
                        "id",
                        generateNotificationId(
                            packageName = obj.optString("package", ""),
                            timestamp = obj.optLong("timestamp", System.currentTimeMillis()),
                        ),
                    )
                    shouldRewrite = true
                }
                if (!obj.has("isRead")) {
                    obj.put("isRead", false)
                    shouldRewrite = true
                }
                if (isDuplicate(deduped, obj)) {
                    shouldRewrite = true
                    continue
                }
                deduped.put(obj)
                result.add(toNotificationMap(obj))
            }
            if (shouldRewrite || deduped.length() != array.length()) {
                prefs.edit().putString(KEY_NOTIFICATIONS, deduped.toString()).apply()
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to load notifications", e)
        }
        return result
    }

    fun setNotificationsReadStatus(
        context: Context,
        notificationIds: Collection<String>,
        isRead: Boolean,
    ): Int {
        val idSet = notificationIds.map { it.trim() }.filter { it.isNotBlank() }.toSet()
        if (idSet.isEmpty()) {
            return 0
        }
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val array = readArray(prefs.getString(KEY_NOTIFICATIONS, null))
        var updatedCount = 0

        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            val id = obj.optString("id", "")
            if (idSet.contains(id) && obj.optBoolean("isRead", false) != isRead) {
                obj.put("isRead", isRead)
                updatedCount++
            }
        }
        if (updatedCount > 0) {
            prefs.edit().putString(KEY_NOTIFICATIONS, array.toString()).apply()
        }
        return updatedCount
    }

    fun setPackagesReadStatus(
        context: Context,
        packageNames: Collection<String>,
        isRead: Boolean,
    ): Int {
        val packageSet = packageNames.map { it.trim() }.filter { it.isNotBlank() }.toSet()
        if (packageSet.isEmpty()) {
            return 0
        }
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val array = readArray(prefs.getString(KEY_NOTIFICATIONS, null))
        var updatedCount = 0

        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            val packageName = obj.optString("package", "")
            if (packageSet.contains(packageName) && obj.optBoolean("isRead", false) != isRead) {
                obj.put("isRead", isRead)
                updatedCount++
            }
        }
        if (updatedCount > 0) {
            prefs.edit().putString(KEY_NOTIFICATIONS, array.toString()).apply()
        }
        return updatedCount
    }

    fun clear(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(KEY_NOTIFICATIONS)
            .apply()
    }

    fun clearRead(context: Context): Int {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val array = readArray(prefs.getString(KEY_NOTIFICATIONS, null))
        if (array.length() == 0) {
            return 0
        }

        val updated = JSONArray()
        var removedCount = 0
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            if (obj.optBoolean("isRead", false)) {
                removedCount++
                continue
            }
            updated.put(obj)
        }

        if (removedCount == 0) {
            return 0
        }

        if (updated.length() == 0) {
            prefs.edit().remove(KEY_NOTIFICATIONS).apply()
        } else {
            prefs.edit().putString(KEY_NOTIFICATIONS, updated.toString()).apply()
        }
        return removedCount
    }

    private fun readArray(raw: String?): JSONArray {
        if (raw.isNullOrBlank()) {
            return JSONArray()
        }
        return try {
            JSONArray(raw)
        } catch (_: Exception) {
            JSONArray()
        }
    }

    private fun isDuplicate(current: JSONArray, data: Map<String, Any>): Boolean {
        val packageName = (data["package"] as? String).orEmpty()
        val notificationKey = (data["notificationKey"] as? String).orEmpty()
        val title = (data["title"] as? String).orEmpty()
        val text = (data["text"] as? String).orEmpty()
        val timestamp = (data["timestamp"] as? Number)?.toLong() ?: System.currentTimeMillis()
        val category = (data["category"] as? String).orEmpty()
        val isOngoing = parseBoolean(data["isOngoing"])
        val payloadWindowMs = duplicateWindowMillis(
            category = category,
            isOngoing = isOngoing,
            sameKey = false,
        )
        val sameKeyWindowMs = duplicateWindowMillis(
            category = category,
            isOngoing = isOngoing,
            sameKey = true,
        )

        val maxIndex = minOf(current.length(), DUPLICATE_SCAN_LIMIT)
        for (i in 0 until maxIndex) {
            val obj = current.getJSONObject(i)
            val existingPackage = obj.optString("package", "")
            if (existingPackage != packageName) {
                continue
            }

            val existingKey = obj.optString("notificationKey", "")
            val existingTs = obj.optLong("timestamp", 0L)
            val existingTitle = obj.optString("title", "")
            val existingText = obj.optString("text", "")
            val sameKey = notificationKey.isNotBlank() && existingKey == notificationKey
            if (sameKey) {
                val isSamePayload =
                    existingTitle == title &&
                        existingText == text &&
                        existingTs > 0L &&
                        timestamp > 0L &&
                        abs(existingTs - timestamp) <= sameKeyWindowMs
                if (isSamePayload) {
                    return true
                }
                val isCumulativeUpdate =
                    existingTitle == title &&
                        isCumulativeContent(existingText, text) &&
                        existingTs > 0L &&
                        timestamp > 0L &&
                        abs(existingTs - timestamp) <= CUMULATIVE_CONTENT_WINDOW_MS
                if (isCumulativeUpdate) {
                    return true
                }
                continue
            }

            val isSameTimestampPayload = existingTs > 0L &&
                    timestamp > 0L &&
                    existingTitle == title &&
                    existingText == text &&
                    abs(existingTs - timestamp) <= payloadWindowMs
            if (isSameTimestampPayload) {
                return true
            }
        }
        return false
    }

    private fun isDuplicate(current: JSONArray, incoming: JSONObject): Boolean {
        val incomingData = mapOf(
            "package" to incoming.optString("package", ""),
            "notificationKey" to incoming.optString("notificationKey", ""),
            "title" to incoming.optString("title", ""),
            "text" to incoming.optString("text", ""),
            "timestamp" to incoming.optLong("timestamp", System.currentTimeMillis()),
            "category" to incoming.optString("category", ""),
            "isOngoing" to incoming.optBoolean("isOngoing", false),
        )
        return isDuplicate(current, incomingData)
    }

    private fun normalizeIncoming(data: Map<String, Any>): JSONObject {
        val packageName = (data["package"] as? String).orEmpty()
        val appName = (data["appName"] as? String).orEmpty()
        val title = (data["title"] as? String).orEmpty()
        val text = (data["text"] as? String).orEmpty()
        val timestamp = (data["timestamp"] as? Number)?.toLong() ?: System.currentTimeMillis()
        val notificationKey = (data["notificationKey"] as? String).orEmpty()
        val existingId = (data["id"] as? String).orEmpty().trim()
        val id =
            if (existingId.isNotBlank()) {
                existingId
            } else {
                generateNotificationId(packageName = packageName, timestamp = timestamp)
            }

        return JSONObject().apply {
            put("id", id)
            put("package", packageName)
            put("appName", appName)
            put("title", title)
            put("text", text)
            put("timestamp", timestamp)
            put("notificationKey", notificationKey)
            put("isRead", parseBoolean(data["isRead"]))
            put("isOngoing", parseBoolean(data["isOngoing"]))
            put("category", (data["category"] as? String).orEmpty())
        }
    }

    private fun generateNotificationId(packageName: String, timestamp: Long): String {
        return "$packageName:$timestamp:${UUID.randomUUID()}"
    }

    private fun parseBoolean(value: Any?): Boolean {
        return when (value) {
            is Boolean -> value
            is Number -> value.toInt() != 0
            is String -> value.equals("true", ignoreCase = true)
            else -> false
        }
    }

    private fun toNotificationMap(obj: JSONObject): Map<String, Any> {
        return mapOf(
            "id" to obj.optString("id", ""),
            "package" to obj.optString("package", ""),
            "appName" to obj.optString("appName", ""),
            "title" to obj.optString("title", ""),
            "text" to obj.optString("text", ""),
            "timestamp" to obj.optLong("timestamp", System.currentTimeMillis()),
            "isRead" to obj.optBoolean("isRead", false),
            "isOngoing" to obj.optBoolean("isOngoing", false),
            "category" to obj.optString("category", ""),
        )
    }

    private fun duplicateWindowMillis(
        category: String,
        isOngoing: Boolean,
        sameKey: Boolean,
    ): Long {
        val normalizedCategory = category.trim().lowercase()
        val isHighFrequencyCategory =
            normalizedCategory == "transport" ||
                normalizedCategory == "call" ||
                normalizedCategory == "progress" ||
                normalizedCategory == "service" ||
                normalizedCategory == "navigation"

        if (isOngoing || isHighFrequencyCategory) {
            return HIGH_FREQUENCY_CONTENT_WINDOW_MS
        }
        if (sameKey) {
            return SAME_KEY_CONTENT_WINDOW_MS
        }
        return DEFAULT_CONTENT_WINDOW_MS
    }

    private fun isCumulativeContent(previous: String, current: String): Boolean {
        val prev = normalizeText(previous)
        val curr = normalizeText(current)
        if (prev.isBlank() || curr.isBlank()) {
            return false
        }
        if (curr == prev) {
            return true
        }
        if (!curr.startsWith(prev)) {
            return false
        }
        val delta = curr.removePrefix(prev).trim()
        return delta.isNotBlank() && delta.length <= 220
    }

    private fun normalizeText(value: String): String {
        return value.trim().replace(Regex("\\s+"), " ")
    }

    private fun debugLog(message: String) {
        if (Log.isLoggable(TAG, Log.DEBUG)) {
            Log.d(TAG, message)
        }
    }
}
