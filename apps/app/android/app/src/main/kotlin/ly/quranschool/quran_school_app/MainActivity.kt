package ly.quranschool.quran_school_app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import com.google.firebase.FirebaseApp
import com.google.firebase.messaging.FirebaseMessaging
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "quran_school/push").setMethodCallHandler { call, result ->
            // Empty when the build had no google-services.json.
            val configured = FirebaseApp.getApps(this).isNotEmpty()
            when (call.method) {
                "token" -> if (!configured) {
                    result.success(null)
                } else {
                    askToNotify()
                    FirebaseMessaging.getInstance().token.addOnCompleteListener { task ->
                        result.success(if (task.isSuccessful) task.result else null)
                    }
                }
                "forget" -> if (!configured) {
                    result.success(null)
                } else {
                    // Offline the deletion fails; the server drops the address the next time it is refused.
                    FirebaseMessaging.getInstance().deleteToken()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun askToNotify() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        }
    }
}
