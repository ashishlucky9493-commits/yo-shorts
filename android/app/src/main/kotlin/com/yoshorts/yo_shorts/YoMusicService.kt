package com.yoshorts.yo_shorts

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.media.MediaMetadata
import android.media.session.MediaSession
import android.media.session.PlaybackState
import android.os.Build
import android.os.IBinder

class YoMusicService : Service() {

    private var mediaSession: MediaSession? = null
    private var currentTitle: String = "YO shorts Music"
    private var currentArtist: String = "Background Player"
    private var isPlaying: Boolean = false
    private var durationMs: Long = 0L
    private var positionMs: Long = 0L

    override fun onCreate() {
        super.onCreate()
        createChannel()
        mediaSession = MediaSession(this, "YoShortsMediaSession").apply {
            setCallback(object : MediaSession.Callback() {
                override fun onPlay() = forwardToFlutter("play_pause")
                override fun onPause() = forwardToFlutter("play_pause")
                override fun onSkipToNext() = forwardToFlutter("next")
                override fun onSkipToPrevious() = forwardToFlutter("prev")
                override fun onStop() = forwardToFlutter("stop")
            })
            isActive = true
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val action = intent?.action
        when (action) {
            ACTION_UPDATE -> {
                currentTitle = intent.getStringExtra("title") ?: currentTitle
                currentArtist = intent.getStringExtra("artist") ?: currentArtist
                isPlaying = intent.getBooleanExtra("isPlaying", isPlaying)
                durationMs = intent.getLongExtra("durationMs", durationMs)
                positionMs = intent.getLongExtra("positionMs", positionMs)
                updateSessionAndNotification()
                YoMusicWidgetProvider.updateAll(this, currentTitle, currentArtist, isPlaying)
            }
            ACTION_PREV -> forwardToFlutter("prev")
            ACTION_PLAY_PAUSE -> forwardToFlutter("play_pause")
            ACTION_NEXT -> forwardToFlutter("next")
            ACTION_STOP -> {
                forwardToFlutter("stop")
                stopMusicForeground()
            }
            ACTION_CLEAR -> {
                stopMusicForeground()
            }
        }
        return START_NOT_STICKY
    }

    private fun stopMusicForeground() {
        YoMusicWidgetProvider.updateAll(this, "YO shorts Music", "Tap to play songs", false)
        mediaSession?.isActive = false
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }

    private fun updateSessionAndNotification() {
        val session = mediaSession ?: return
        session.isActive = true

        val stateBuilder = PlaybackState.Builder()
            .setActions(
                PlaybackState.ACTION_PLAY or
                    PlaybackState.ACTION_PAUSE or
                    PlaybackState.ACTION_PLAY_PAUSE or
                    PlaybackState.ACTION_SKIP_TO_NEXT or
                    PlaybackState.ACTION_SKIP_TO_PREVIOUS or
                    PlaybackState.ACTION_STOP
            )
            .setState(
                if (isPlaying) PlaybackState.STATE_PLAYING else PlaybackState.STATE_PAUSED,
                positionMs,
                if (isPlaying) 1.0f else 0.0f
            )
        session.setPlaybackState(stateBuilder.build())

        val largeIcon = BitmapFactory.decodeResource(resources, R.mipmap.ic_launcher)
        val metadata = MediaMetadata.Builder()
            .putString(MediaMetadata.METADATA_KEY_TITLE, currentTitle)
            .putString(MediaMetadata.METADATA_KEY_ARTIST, currentArtist)
            .putString(MediaMetadata.METADATA_KEY_ALBUM, "YO shorts Music")
            .putLong(MediaMetadata.METADATA_KEY_DURATION, durationMs)
            .putBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART, largeIcon)
            .build()
        session.setMetadata(metadata)

        val openIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPending = PendingIntent.getActivity(
            this,
            1,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setLargeIcon(largeIcon)
            .setContentTitle(currentTitle)
            .setContentText(currentArtist)
            .setSubText("YO shorts")
            .setContentIntent(contentPending)
            .setOngoing(isPlaying)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOnlyAlertOnce(true)
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_previous,
                    "Previous",
                    serviceAction(ACTION_PREV, 2)
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play,
                    if (isPlaying) "Pause" else "Play",
                    serviceAction(ACTION_PLAY_PAUSE, 3)
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_media_next,
                    "Next",
                    serviceAction(ACTION_NEXT, 4)
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    android.R.drawable.ic_menu_close_clear_cancel,
                    "Close",
                    serviceAction(ACTION_STOP, 5)
                ).build()
            )
            .setStyle(
                Notification.MediaStyle()
                    .setMediaSession(session.sessionToken)
                    .setShowActionsInCompactView(0, 1, 2)
            )
            .build()

        startForeground(NOTIFICATION_ID, notification)
    }

    private fun serviceAction(action: String, reqCode: Int): PendingIntent {
        val intent = Intent(this, YoMusicService::class.java).apply { this.action = action }
        return PendingIntent.getService(
            this,
            reqCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val existing = nm.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "YO shorts Music Playback",
                    NotificationManager.IMPORTANCE_LOW
                ).apply {
                    description = "Lock-screen and background music controls"
                    setShowBadge(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                nm.createNotificationChannel(channel)
            }
        }
    }

    private fun forwardToFlutter(action: String) {
        mediaActionHandler?.invoke(action)
    }

    override fun onDestroy() {
        mediaSession?.release()
        mediaSession = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        const val CHANNEL_ID = "yo_shorts_music_channel"
        const val NOTIFICATION_ID = 7071
        const val ACTION_UPDATE = "com.yoshorts.action.UPDATE"
        const val ACTION_CLEAR = "com.yoshorts.action.CLEAR"
        const val ACTION_PREV = "com.yoshorts.action.PREV"
        const val ACTION_PLAY_PAUSE = "com.yoshorts.action.PLAY_PAUSE"
        const val ACTION_NEXT = "com.yoshorts.action.NEXT"
        const val ACTION_STOP = "com.yoshorts.action.STOP"

        var mediaActionHandler: ((String) -> Unit)? = null

        fun dispatchAction(context: Context, action: String) {
            val handler = mediaActionHandler
            if (handler != null) {
                handler(action.substringAfterLast('.').lowercase())
            } else {
                val open = Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
                }
                context.startActivity(open)
            }
        }
    }
}
