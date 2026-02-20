package com.example.notification_vault

import android.content.Context
import android.util.Log
import kotlin.math.abs
import org.json.JSONArray
import org.json.JSONObject

object NotificationStore {
    private const val PREFS_NAME = "notification_vault_prefs"
    private const val KEY_NOTIFICATIONS = "notifications"
    private const val MAX_NOTIFICATIONS = 500
    private const val DUPLICATE_SCAN_LIMIT = 80
    private const val SAME_CONTENT_WINDOW_MS = 1500L
    private const val TAG = "NotificationStore"

    fun save(context: Context, data: Map<String, Any>): Boolean {
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val current = readArray(prefs.getString(KEY_NOTIFICATIONS, null))
            if (isDuplicate(current, data)) {
                Log.d(TAG, "Skipped duplicate notification")
                return false
            }

            val updated = JSONArray()
            updated.put(JSONObject(data))

            var count = 1
            for (i in 0 until current.length()) {
                if (count >= MAX_NOTIFICATIONS) {
                    break
                }
                updated.put(current.getJSONObject(i))
                count++
            }

            prefs.edit().putString(KEY_NOTIFICATIONS, updated.toString()).apply()
            return true
        } catch (e: Exception) {
            Log.e(TAG, "Failed to save notification", e)
            return false
        }
    }

    fun load(context: Context): List<Map<String, Any>> {
        val result = mutableListOf<Map<String, Any>>()
        try {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val array = readArray(prefs.getString(KEY_NOTIFICATIONS, null))
            val deduped = JSONArray()

            for (i in 0 until array.length()) {
                val obj = array.getJSONObject(i)
                if (isDuplicate(deduped, obj)) {
                    continue
                }
                deduped.put(obj)
                result.add(
                    mapOf(
                        "package" to obj.optString("package", ""),
                        "appName" to obj.optString("appName", ""),
                        "title" to obj.optString("title", ""),
                        "text" to obj.optString("text", ""),
                        "timestamp" to obj.optLong("timestamp", System.currentTimeMillis()),
                    ),
                )
            }
            if (deduped.length() != array.length()) {
                prefs.edit().putString(KEY_NOTIFICATIONS, deduped.toString()).apply()
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to load notifications", e)
        }
        return result
    }

    fun clear(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .remove(KEY_NOTIFICATIONS)
            .apply()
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
                // Messaging apps can reuse notification keys while content changes.
                // Skip only if payload is actually equivalent.
                val isSamePayload =
                    existingTitle == title &&
                        existingText == text &&
                        existingTs > 0L &&
                        timestamp > 0L &&
                        abs(existingTs - timestamp) <= SAME_CONTENT_WINDOW_MS
                if (isSamePayload) {
                    return true
                }
                continue
            }

            val isSameTimestampPayload =
                existingTs == timestamp &&
                    existingTs > 0L &&
                    existingTitle == title &&
                    existingText == text
            if (isSameTimestampPayload) {
                return true
            }

            val isNearDuplicateContent =
                existingTitle == title &&
                    existingText == text &&
                    existingTs > 0L &&
                    timestamp > 0L &&
                    abs(existingTs - timestamp) <= SAME_CONTENT_WINDOW_MS
            if (isNearDuplicateContent) {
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
        )
        return isDuplicate(current, incomingData)
    }
}
