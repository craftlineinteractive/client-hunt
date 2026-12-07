package com.craftlineinteractive.clienthunt

import android.app.UiModeManager
import android.os.Build
import androidx.annotation.RequiresApi
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The launch window is drawn from the app's resources before Flutter
        // starts, so the app's own Dark choice has to reach Android as well.
        // setApplicationNightMode persists per app, which is what makes the
        // *next* launch pick values-night. Below Android 12 there is no
        // per-app switch and this is a no-op.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "clienthunt/app_night_mode",
        ).setMethodCallHandler { call, result ->
            if (call.method != "apply") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) {
                result.success(false)
                return@setMethodCallHandler
            }
            try {
                applyNightMode(call.arguments as? String)
                result.success(true)
            } catch (error: Exception) {
                // A theme switch must never crash the app.
                result.error("night_mode_failed", error.message, null)
            }
        }
    }

    @RequiresApi(Build.VERSION_CODES.S)
    private fun applyNightMode(mode: String?) {
        val manager = getSystemService(UiModeManager::class.java) ?: return
        manager.setApplicationNightMode(
            when (mode) {
                "dark" -> UiModeManager.MODE_NIGHT_YES
                "light" -> UiModeManager.MODE_NIGHT_NO
                else -> UiModeManager.MODE_NIGHT_AUTO
            },
        )
    }
}
