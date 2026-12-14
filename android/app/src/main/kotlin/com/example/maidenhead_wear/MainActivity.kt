package gay.config.maidenhead_wear

import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "gay.config.maidenhead_wear/device",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasGpsHardware" -> result.success(
                    packageManager.hasSystemFeature(PackageManager.FEATURE_LOCATION_GPS),
                )
                else -> result.notImplemented()
            }
        }
    }
}
