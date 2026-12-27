package org.luke.weather

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "org.luke.weather/permissions")
            .setMethodCallHandler { call, result ->
                if (call.method == "requestBackgroundLocation") {
                    requestBackgroundLocation(result)
                } else {
                    result.notImplemented()
                }
            }
    }

    /**
     * Geolocator asks for all location permissions at once, which Android 11 and newer ignore if
     * the one for the background is among them.
     */
    private fun requestBackgroundLocation(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 29) return result.success(true)
        pendingResult?.success(false)
        pendingResult = result
        requestPermissions(
            arrayOf(Manifest.permission.ACCESS_BACKGROUND_LOCATION),
            BACKGROUND_LOCATION_REQUEST,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != BACKGROUND_LOCATION_REQUEST) return
        pendingResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        pendingResult = null
    }

    private companion object {
        const val BACKGROUND_LOCATION_REQUEST = 4201
    }
}
