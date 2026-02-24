package com.example.notification_vault

import android.content.Context
import android.content.pm.ApplicationInfo
import org.json.JSONObject

object AppCaptureSettingsStore {
    private const val PREFS_NAME = "notification_vault_prefs"
    private const val KEY_CAPTURE_SETTINGS = "capture_settings"

    fun setCaptureEnabled(context: Context, packageName: String, isEnabled: Boolean) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val settings = readSettings(prefs.getString(KEY_CAPTURE_SETTINGS, null))
        settings.put(packageName, isEnabled)
        prefs.edit().putString(KEY_CAPTURE_SETTINGS, settings.toString()).apply()
    }

    fun isCaptureEnabled(
        context: Context,
        packageName: String,
        isSystemApp: Boolean? = null,
    ): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val settings = readSettings(prefs.getString(KEY_CAPTURE_SETTINGS, null))
        if (settings.has(packageName)) {
            return settings.optBoolean(packageName, true)
        }
        return !(isSystemApp ?: isSystemApp(context, packageName))
    }

    fun isSystemApp(context: Context, packageName: String): Boolean {
        return try {
            val appInfo = context.packageManager.getApplicationInfo(packageName, 0)
            isSystemApp(appInfo)
        } catch (_: Exception) {
            false
        }
    }

    fun isSystemApp(appInfo: ApplicationInfo): Boolean {
        val flags = appInfo.flags
        return (flags and ApplicationInfo.FLAG_SYSTEM) != 0 ||
            (flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) != 0
    }

    private fun readSettings(raw: String?): JSONObject {
        if (raw.isNullOrBlank()) {
            return JSONObject()
        }
        return try {
            JSONObject(raw)
        } catch (_: Exception) {
            JSONObject()
        }
    }
}
