package com.offlinearcade.offline_games

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.SoundPool
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var audio: ArcadeAudio? = null
    private var channel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val player = ArcadeAudio(this)
        audio = player
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "offline_arcade/audio").also {
            it.setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "settings" -> {
                            player.configure(
                                call.argument<Boolean>("music") ?: false,
                                call.argument<Boolean>("effects") ?: true,
                                (call.argument<Number>("musicVolume")?.toFloat() ?: 0.45f),
                                (call.argument<Number>("effectsVolume")?.toFloat() ?: 0.7f)
                            )
                            result.success(true)
                        }
                        "effect" -> {
                            result.success(player.play(call.argument<String>("name") ?: "tap"))
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("AUDIO", e.message, null)
                }
            }
        }
    }

    override fun onResume() {
        super.onResume()
        audio?.foreground(true)
    }

    override fun onPause() {
        audio?.foreground(false)
        super.onPause()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        channel?.setMethodCallHandler(null)
        channel = null
        audio?.close()
        audio = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}

/** Locally packaged original audio; no internet, downloads or permissions. */
private class ArcadeAudio(private val context: Context) {
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_GAME)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
        .build()
    private val manager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val pool = SoundPool.Builder().setMaxStreams(4).setAudioAttributes(attributes).build()
    private val loaded = mutableSetOf<Int>()
    private val sounds = mutableMapOf<String, Int>()
    private var music: MediaPlayer? = null
    private var musicEnabled = false
    private var effectsEnabled = true
    private var musicVolume = 0.45f
    private var effectsVolume = 0.7f
    private var active = false
    private var focus = false
    private var focusRequested = false
    private val streams = ArrayDeque<Int>()
    private var focusRequest: AudioFocusRequest? = null
    private var closed = false

    private val focusListener = AudioManager.OnAudioFocusChangeListener { change ->
        if (!closed) {
            focus = change == AudioManager.AUDIOFOCUS_GAIN
            if (focus) {
                updateMusic()
            } else {
                music?.pause()
                stopEffects()
            }
        }
    }

    init {
        pool.setOnLoadCompleteListener { _, sample, status ->
            if (!closed && status == 0) loaded.add(sample)
        }
        val resources = mapOf(
            "tap" to R.raw.arcade_tap,
            "correct" to R.raw.arcade_correct,
            "wrong" to R.raw.arcade_wrong,
            "finish" to R.raw.arcade_finish,
            "achievement" to R.raw.arcade_achievement,
            "pad0" to R.raw.arcade_pad0,
            "pad1" to R.raw.arcade_pad1,
            "pad2" to R.raw.arcade_pad2,
            "pad3" to R.raw.arcade_pad3
        )
        resources.forEach { (name, id) -> sounds[name] = pool.load(context, id, 1) }
    }

    fun configure(bg: Boolean, fx: Boolean, bgVolume: Float, fxVolume: Float) {
        musicEnabled = bg
        effectsEnabled = fx
        musicVolume = bgVolume.coerceIn(0f, 1f)
        effectsVolume = fxVolume.coerceIn(0f, 1f)
        if (!effectsEnabled) stopEffects()
        updateFocus()
        updateMusic()
    }

    fun foreground(value: Boolean) {
        active = value
        if (!value) stopEffects()
        updateFocus()
        updateMusic()
    }

    @Suppress("DEPRECATION")
    private fun updateFocus() {
        if (active && musicEnabled && musicVolume > 0f) {
            if (focusRequested) return
            val granted = if (Build.VERSION.SDK_INT >= 26) {
                val request = focusRequest ?: AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                    .setAudioAttributes(attributes)
                    .setOnAudioFocusChangeListener(focusListener)
                    .build().also { focusRequest = it }
                manager.requestAudioFocus(request)
            } else {
                manager.requestAudioFocus(focusListener, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
            }
            focus = granted == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
            focusRequested = focus
        } else if (focusRequested) {
            if (Build.VERSION.SDK_INT >= 26) {
                focusRequest?.let { manager.abandonAudioFocusRequest(it) }
            } else {
                manager.abandonAudioFocus(focusListener)
            }
            focus = false
            focusRequested = false
        }
    }

    private fun updateMusic() {
        if (closed) return
        if (active && musicEnabled && musicVolume > 0f && focus) {
            if (music == null) {
                music = MediaPlayer.create(context, R.raw.arcade_loop, attributes, AudioManager.AUDIO_SESSION_ID_GENERATE)
                music?.isLooping = true
            }
            music?.setVolume(musicVolume, musicVolume)
            if (music?.isPlaying == false) music?.start()
        } else {
            music?.pause()
        }
    }

    private fun stopEffects() {
        streams.forEach { pool.stop(it) }
        streams.clear()
    }

    fun play(name: String): Boolean {
        if (!effectsEnabled || !active || closed || (musicEnabled && musicVolume > 0f && !focus)) return false
        val sample = sounds[name] ?: return false
        if (!loaded.contains(sample)) return false
        val stream = pool.play(sample, effectsVolume, effectsVolume, 1, 0, 1f)
        if (stream == 0) return false
        if (streams.size >= 16) streams.removeFirst()
        streams.addLast(stream)
        return true
    }

    fun close() {
        foreground(false)
        closed = true
        pool.release()
        music?.release()
        music = null
    }
}
