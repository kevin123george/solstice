package com.solstice.studio.solstice_mobile

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var audioEngine: SolsticeAudioEngine? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val engine = SolsticeAudioEngine()
        audioEngine = engine

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.solstice.studio/native"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "updateAudio" -> {
                    @Suppress("UNCHECKED_CAST")
                    val args = call.arguments as? Map<String, Any?>
                    if (args != null) {
                        engine.update(args)
                    }
                    result.success(null)
                }
                "playChime" -> {
                    engine.playChime()
                    result.success(null)
                }
                "getLevels" -> {
                    val (rms, bands) = engine.currentLevels()
                    result.success(
                        mapOf(
                            "rms" to rms,
                            "channels" to bands
                        )
                    )
                }
                "getStoragePath" -> {
                    val dir = File(filesDir, "Solstice")
                    if (!dir.exists()) dir.mkdirs()
                    result.success(dir.absolutePath)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        audioEngine?.stop()
        audioEngine = null
        super.onDestroy()
    }
}
