package com.smokefree.smokefree

import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smokefree/admob")
            .setMethodCallHandler { call, result ->
                if (call.method == "getAppId") {
                    val metadata = packageManager.getApplicationInfo(
                        packageName,
                        PackageManager.GET_META_DATA
                    ).metaData
                    result.success(metadata?.getString("com.google.android.gms.ads.APPLICATION_ID"))
                } else {
                    result.notImplemented()
                }
            }
    }
}
