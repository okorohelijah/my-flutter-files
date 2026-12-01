package dev.flutter.check.checklist_app

import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
  companion object {
    private const val CHANNEL = "dev.flutter.check.checklist_app/info"
    private const val META_KEY = "io.flutter.embedding.android.EnableSystemContextMenu"
  }

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler {
      call,
      result ->
      if (call.method == "getDeviceInfo") {
        val appInfo =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
              packageManager.getApplicationInfo(
                  packageName,
                  PackageManager.ApplicationInfoFlags.of(PackageManager.GET_META_DATA.toLong()),
              )
            } else {
              @Suppress("DEPRECATION")
              packageManager.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
            }
        val metaData = appInfo.metaData
        val keyPresent = metaData?.containsKey(META_KEY) ?: false
        val keyValue = if (keyPresent) metaData!!.getBoolean(META_KEY, false) else null
        result.success(
            mapOf(
                "release" to Build.VERSION.RELEASE,
                "sdkInt" to Build.VERSION.SDK_INT,
                "manifestKeyPresent" to keyPresent,
                "manifestKeyValue" to keyValue,
                "packageName" to packageName,
            )
        )
      } else {
        result.notImplemented()
      }
    }
  }
}
