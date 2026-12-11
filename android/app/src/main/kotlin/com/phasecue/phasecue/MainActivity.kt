package com.phasecue.phasecue

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val PLATFORM_CHANNEL = "com.phasecue.phasecue/platform"
    }

    private var platformChannel: MethodChannel? = null
    private var initialDeepLink: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        extractViewDeepLink(intent)?.let { initialDeepLink = it }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        platformChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            PLATFORM_CHANNEL,
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "getInitialDeepLink" -> {
                        val link = initialDeepLink
                        initialDeepLink = null
                        result.success(link)
                    }
                    "setWindowTheme" -> result.success(null)
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val deepLink = extractViewDeepLink(intent) ?: return
        if (platformChannel != null) {
            platformChannel?.invokeMethod("onDeepLink", deepLink)
        } else {
            initialDeepLink = deepLink
        }
    }

    override fun onDestroy() {
        platformChannel?.setMethodCallHandler(null)
        platformChannel = null
        super.onDestroy()
    }

    private fun extractViewDeepLink(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) return null
        val uri = intent.data ?: return null
        if (!uri.scheme.equals("phasecue", ignoreCase = true)) return null
        return uri.toString()
    }
}
