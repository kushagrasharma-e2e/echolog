package com.example.echolog

import android.content.Context
import android.util.Log
import java.util.UUID
import org.json.JSONArray
import org.json.JSONObject

object NotificationStore {
    private const val PREFS_NAME = "echolog_prefs"
    private const val KEY_NOTIFICATIONS = "notifications"
    private const val DUPLICATE_SCAN_LIMIT = 80
    private const val ONGOING_DUPLICATE_WINDOW_MS = 5 * 60 * 1000L
    private const val TAG = "NotificationStore"

    fun save(context: Context, data: Map<String, Any>): Map<String, Any>? {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val current = readArray(prefs.getString(KEY_NOTIFICATIONS, null))
            val normalized = normalizeIncoming(data)
            if (isDuplicate(current = current, incoming = normalized)) {
                debugLog("Skipped duplicate notification")
                return emptyMap()
            }

            val updated = JSONArray()
            updated.put(normalized)

            for (i in 0 until current.length()) {
                updated.put(current.getJSONObject(i))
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
            val normalizedArray = JSONArray()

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
                normalizedArray.put(obj)
                result.add(toNotificationMap(obj))
            }
            if (shouldRewrite) {
                prefs.edit().putString(KEY_NOTIFICATIONS, normalizedArray.toString()).apply()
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

    fun deleteByPackages(
        context: Context,
        packageNames: Collection<String>,
    ): Int {
        val packageSet = packageNames.map { it.trim() }.filter { it.isNotBlank() }.toSet()
        if (packageSet.isEmpty()) {
            return 0
        }

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val array = readArray(prefs.getString(KEY_NOTIFICATIONS, null))
        if (array.length() == 0) {
            return 0
        }

        val updated = JSONArray()
        var removedCount = 0
        for (i in 0 until array.length()) {
            val obj = array.getJSONObject(i)
            val packageName = obj.optString("package", "")
            if (packageSet.contains(packageName)) {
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

    private fun isDuplicate(current: JSONArray, incoming: JSONObject): Boolean {
        val incomingPackage = incoming.optString("package", "").trim()
        val incomingTitle = incoming.optString("title", "").trim()
        val incomingText = incoming.optString("text", "").trim()
        val incomingKey = incoming.optString("notificationKey", "").trim()
        val incomingTimestamp = incoming.optLong("timestamp", 0L)
        val incomingIsOngoing = incoming.optBoolean("isOngoing", false)

        if (incomingPackage.isEmpty()) {
            return false
        }

        val scanLimit = minOf(current.length(), DUPLICATE_SCAN_LIMIT)
        for (i in 0 until scanLimit) {
            val existing = current.getJSONObject(i)
            if (!matchesBasePayload(existing = existing, incomingPackage = incomingPackage, incomingTitle = incomingTitle, incomingText = incomingText)) {
                continue
            }

            if (incomingIsOngoing && existing.optBoolean("isOngoing", false)) {
                if (!isWithinWindow(existingTimestamp = existing.optLong("timestamp", 0L), incomingTimestamp = incomingTimestamp, windowMs = ONGOING_DUPLICATE_WINDOW_MS)) {
                    continue
                }
                val existingKey = existing.optString("notificationKey", "").trim()
                if (incomingKey.isNotBlank() && existingKey.isNotBlank() && incomingKey != existingKey) {
                    continue
                }
                return true
            }
        }
        return false
    }

    private fun matchesBasePayload(
        existing: JSONObject,
        incomingPackage: String,
        incomingTitle: String,
        incomingText: String,
    ): Boolean {
        val existingPackage = existing.optString("package", "").trim()
        if (existingPackage != incomingPackage) {
            return false
        }

        val existingTitle = existing.optString("title", "").trim()
        if (existingTitle != incomingTitle) {
            return false
        }

        val existingText = existing.optString("text", "").trim()
        return existingText == incomingText
    }

    private fun isWithinWindow(existingTimestamp: Long, incomingTimestamp: Long, windowMs: Long): Boolean {
        if (existingTimestamp <= 0L || incomingTimestamp <= 0L) {
            return true
        }
        return kotlin.math.abs(existingTimestamp - incomingTimestamp) <= windowMs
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

    private fun debugLog(message: String) {
        if (Log.isLoggable(TAG, Log.DEBUG)) {
            Log.d(TAG, message)
        }
    }
}
