package io.github.myw411.enstudy_app

import android.media.MediaPlayer
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var player: MediaPlayer? = null
    private val prefs by lazy { getSharedPreferences("lesson_progress", MODE_PRIVATE) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "enstudy/offline")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "read" -> result.success(prefs.getString("progress", null))
                        "write" -> {
                            val json = requireNotNull(call.argument<String>("json"))
                            check(prefs.edit().putString("progress", json).commit())
                            result.success(null)
                        }
                        "stop" -> { stopSound(); result.success(null) }
                        "play" -> {
                            val file = requireNotNull(call.argument<String>("file"))
                            require(file.matches(Regex("[a-z-]+\\.wav")))
                            val key = FlutterInjector.instance().flutterLoader()
                                .getLookupKeyForAsset("lesson-demos/amr-obstacle-response/" + file)
                            stopSound()
                            val clip = File(cacheDir, file)
                            assets.open(key).use { input -> clip.outputStream().use { input.copyTo(it) } }
                            val next = MediaPlayer()
                            player = next
                            next.setDataSource(clip.absolutePath)
                            next.isLooping = call.argument<Boolean>("loop") == true
                            next.setOnCompletionListener { if (player === it) stopSound() }
                            next.setOnErrorListener { _, _, _ -> stopSound(); true }
                            next.prepare()
                            next.start()
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    if (call.method == "play") stopSound()
                    result.error("offline", e.message, null)
                }
            }
    }

    private fun stopSound() {
        player?.release()
        player = null
    }

    override fun onPause() {
        stopSound()
        super.onPause()
    }
}
