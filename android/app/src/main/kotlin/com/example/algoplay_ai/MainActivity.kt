package com.example.algoplay_ai

import android.content.Intent
import android.os.Handler
import android.os.Looper
import com.unity3d.player.UnityPlayerActivity
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

object UnityBridgeHolder {
    private const val CHANNEL_NAME = "algoplay/unity_bridge"

    var channel: MethodChannel? = null
    private val pendingCommands = ArrayDeque<Pair<String, String>>()
    private val mainHandler = Handler(Looper.getMainLooper())

    private var initialCharacter: String? = null
    private var initialLevel: Int? = null
    private var initialGraphics: String? = null
    private var initialFps: Int? = null

    fun setInitialConfig(character: String?, level: Int?, graphics: String?, fps: Int?) {
        initialCharacter = character
        initialLevel = level
        initialGraphics = graphics
        initialFps = fps
    }

    fun sendOrQueue(method: String, param: String) {
        val sent = invokeUnitySendMessage("GameManager", method, param)
        if (!sent) {
            synchronized(pendingCommands) {
                pendingCommands.addLast(method to param)
            }
        }
    }

    fun flushQueue() {
        val batch = mutableListOf<Pair<String, String>>()
        synchronized(pendingCommands) {
            initialCharacter?.let { batch.add("SetPlayerCharacter" to it) }
            initialGraphics?.let { batch.add("SetGraphics" to it) }
            initialFps?.let { batch.add("SetFPS" to it.toString()) }
            initialLevel?.let { batch.add("LoadLevel" to it.toString()) }

            while (pendingCommands.isNotEmpty()) {
                batch.add(pendingCommands.removeFirst())
            }
        }

        initialCharacter = null
        initialLevel = null
        initialGraphics = null
        initialFps = null

        for ((method, param) in batch) {
            invokeUnitySendMessage("GameManager", method, param)
        }
    }

    private fun invokeUnitySendMessage(gameObject: String, method: String, param: String): Boolean {
        return try {
            val playerClass = Class.forName("com.unity3d.player.UnityPlayer")
            val currentActivityField = runCatching { playerClass.getField("currentActivity") }.getOrNull()
            val currentActivity = currentActivityField?.get(null)
            if (currentActivity == null) return false

            val sendMethod = playerClass.getMethod(
                "UnitySendMessage",
                String::class.java,
                String::class.java,
                String::class.java
            )
            sendMethod.invoke(null, gameObject, method, param)
            true
        } catch (_: Throwable) {
            false
        }
    }

    @JvmStatic
    fun onUnityMessage(message: String) {
        mainHandler.post {
            if (message.startsWith("UNITY_READY")) {
                flushQueue()
            }
            channel?.invokeMethod("onUnityMessage", message)
        }
    }
}

class MainActivity : FlutterActivity() {
    private val channelName = "algoplay/unity_bridge"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        UnityBridgeHolder.channel = methodChannel

        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "openUnity" -> {
                    val character = call.argument<String>("character")
                    val level = call.argument<Int>("level")
                    val graphics = call.argument<String>("graphics")
                    val fps = call.argument<Int>("fps")

                    UnityBridgeHolder.setInitialConfig(character, level, graphics, fps)

                    val intent = Intent(this, UnityPlayerActivity::class.java).apply {
                        addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                    }
                    startActivity(intent)
                    result.success(true)
                }

                "sendToUnity" -> {
                    val method = call.argument<String>("method")
                    val param = call.argument<String>("param") ?: ""
                    if (method.isNullOrBlank()) {
                        result.error("INVALID_ARGS", "method is required", null)
                        return@setMethodCallHandler
                    }
                    UnityBridgeHolder.sendOrQueue(method, param)
                    result.success(true)
                }

                "bringFlutterToFront" -> {
                    val intent = Intent(this, MainActivity::class.java).apply {
                        addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                    }
                    startActivity(intent)
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        UnityBridgeHolder.channel?.setMethodCallHandler(null)
        super.onDestroy()
    }
}
