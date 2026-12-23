package com.rey.azyx

import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.res.Configuration
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
import android.util.Rational
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val PIP_CHANNEL = "com.azyx.app/pip"
    private val ACTION_PLAY = "com.rey.azyx.PIP_PLAY"
    private val ACTION_PAUSE = "com.rey.azyx.PIP_PAUSE"
    private val ACTION_FORWARD = "com.rey.azyx.PIP_FORWARD"
    private val ACTION_BACKWARD = "com.rey.azyx.PIP_BACKWARD"

    private var pipAutoEnterEnabled = false
    private var isPlaying = true

    private val pipReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent == null) return
            val engine = flutterEngine ?: return
            val methodChannel = MethodChannel(engine.dartExecutor.binaryMessenger, PIP_CHANNEL)
            when (intent.action) {
                ACTION_PLAY -> {
                    isPlaying = true
                    methodChannel.invokeMethod("onPipPlay", null)
                    updatePipActions()
                }
                ACTION_PAUSE -> {
                    isPlaying = false
                    methodChannel.invokeMethod("onPipPause", null)
                    updatePipActions()
                }
                ACTION_FORWARD -> {
                    methodChannel.invokeMethod("onPipForward", null)
                }
                ACTION_BACKWARD -> {
                    methodChannel.invokeMethod("onPipBackward", null)
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.azyx.app/installer").setMethodCallHandler { call, result ->
            if (call.method == "installApk") {
                val path = call.argument<String>("path")
                if (path.isNullOrBlank()) {
                    result.error("INVALID_PATH", "APK path is empty", null)
                    return@setMethodCallHandler
                }
                try {
                    val file = File(path)
                    val uri = FileProvider.getUriForFile(
                        this,
                        "${applicationContext.packageName}.fileprovider",
                        file
                    )
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(uri, "application/vnd.android.package-archive")
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("INSTALL_ERROR", e.message, null)
                }
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PIP_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "isPipAvailable" -> {
                    result.success(Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                }
                "isPipActive" -> {
                    val active = Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && isInPictureInPictureMode
                    result.success(active)
                }
                "enterPip" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        try {
                            val w = (call.argument<Int>("width") ?: 16).coerceAtLeast(1)
                            val h = (call.argument<Int>("height") ?: 9).coerceAtLeast(1)
                            val params = PictureInPictureParams.Builder()
                                .setAspectRatio(Rational(w, h))
                                .build()
                            enterPictureInPictureMode(params)
                            updatePipActions()
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("PIP_ERROR", e.message, null)
                        }
                    } else {
                        result.success(false)
                    }
                }
                "setAutoEnter" -> {
                    pipAutoEnterEnabled = call.argument<Boolean>("enabled") ?: false
                    result.success(null)
                }
                "updatePlaybackState" -> {
                    val playing = call.argument<Boolean>("playing") ?: true
                    isPlaying = playing
                    updatePipActions()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val filter = IntentFilter().apply {
            addAction(ACTION_PLAY)
            addAction(ACTION_PAUSE)
            addAction(ACTION_FORWARD)
            addAction(ACTION_BACKWARD)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(pipReceiver, filter, Context.RECEIVER_EXPORTED)
        } else {
            registerReceiver(pipReceiver, filter)
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            unregisterReceiver(pipReceiver)
        } catch (_: Exception) {}
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (pipAutoEnterEnabled && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                enterPictureInPictureMode(
                    PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9)).build()
                )
                updatePipActions()
            } catch (_: Exception) {}
        }
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        val engine = flutterEngine
        if (engine != null) {
            val methodChannel = MethodChannel(engine.dartExecutor.binaryMessenger, PIP_CHANNEL)
            methodChannel.invokeMethod("onPipModeChanged", isInPictureInPictureMode)
        }
        if (isInPictureInPictureMode) {
            updatePipActions()
        }
    }

    private fun updatePipActions() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val actions = ArrayList<RemoteAction>()

            val backwardIntent = PendingIntent.getBroadcast(
                this,
                1,
                Intent(ACTION_BACKWARD).apply { setPackage(packageName) },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            actions.add(
                RemoteAction(
                    Icon.createWithResource(this, android.R.drawable.ic_media_rew),
                    "Rewind",
                    "Rewind",
                    backwardIntent
                )
            )

            if (isPlaying) {
                val pauseIntent = PendingIntent.getBroadcast(
                    this,
                    2,
                    Intent(ACTION_PAUSE).apply { setPackage(packageName) },
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                actions.add(
                    RemoteAction(
                        Icon.createWithResource(this, android.R.drawable.ic_media_pause),
                        "Pause",
                        "Pause",
                        pauseIntent
                    )
                )
            } else {
                val playIntent = PendingIntent.getBroadcast(
                    this,
                    3,
                    Intent(ACTION_PLAY).apply { setPackage(packageName) },
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                actions.add(
                    RemoteAction(
                        Icon.createWithResource(this, android.R.drawable.ic_media_play),
                        "Play",
                        "Play",
                        playIntent
                    )
                )
            }

            val forwardIntent = PendingIntent.getBroadcast(
                this,
                4,
                Intent(ACTION_FORWARD).apply { setPackage(packageName) },
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            actions.add(
                RemoteAction(
                    Icon.createWithResource(this, android.R.drawable.ic_media_ff),
                    "Forward",
                    "Forward",
                    forwardIntent
                )
            )

            try {
                setPictureInPictureParams(
                    PictureInPictureParams.Builder().setActions(actions).build()
                )
            } catch (_: Exception) {}
        }
    }
}
