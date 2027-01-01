package com.example.yeni_english

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Sesli sohbet açıkken ekran kendiliğinden kapanmasın (bkz. lib/core/ekran_acik.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "yeni_english/ekran")
            .setMethodCallHandler { call, result ->
                if (call.method == "acikTut") {
                    if (call.arguments == true) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
