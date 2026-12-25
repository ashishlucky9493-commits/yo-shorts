package com.yoshorts.yo_shorts

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class YoMusicWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val title = prefs.getString("title", "YO shorts Music") ?: "YO shorts Music"
        val artist = prefs.getString("artist", "Tap to play songs") ?: "Tap to play songs"
        val isPlaying = prefs.getBoolean("isPlaying", false)
        for (id in appWidgetIds) {
            updateSingleWidget(context, appWidgetManager, id, title, artist, isPlaying)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        val action = intent.action ?: return
        if (action == YoMusicService.ACTION_PREV ||
            action == YoMusicService.ACTION_PLAY_PAUSE ||
            action == YoMusicService.ACTION_NEXT ||
            action == YoMusicService.ACTION_STOP
        ) {
            YoMusicService.dispatchAction(context, action)
        }
    }

    companion object {
        const val PREFS_NAME = "yo_music_widget_prefs"

        fun updateAll(
            context: Context,
            title: String,
            artist: String,
            isPlaying: Boolean
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString("title", title)
                .putString("artist", artist)
                .putBoolean("isPlaying", isPlaying)
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, YoMusicWidgetProvider::class.java)
            )
            for (id in ids) {
                updateSingleWidget(context, manager, id, title, artist, isPlaying)
            }
        }

        private fun updateSingleWidget(
            context: Context,
            manager: AppWidgetManager,
            widgetId: Int,
            title: String,
            artist: String,
            isPlaying: Boolean
        ) {
            val views = RemoteViews(context.packageName, R.layout.yo_music_widget)
            views.setTextViewText(R.id.widget_title, title)
            views.setTextViewText(R.id.widget_artist, artist)
            views.setImageViewResource(
                R.id.widget_play_pause,
                if (isPlaying) android.R.drawable.ic_media_pause else android.R.drawable.ic_media_play
            )

            // Open app on root tap
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPending = PendingIntent.getActivity(
                context,
                10,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, openPending)

            // Media buttons
            views.setOnClickPendingIntent(
                R.id.widget_prev,
                actionPending(context, YoMusicService.ACTION_PREV, 11)
            )
            views.setOnClickPendingIntent(
                R.id.widget_play_pause,
                actionPending(context, YoMusicService.ACTION_PLAY_PAUSE, 12)
            )
            views.setOnClickPendingIntent(
                R.id.widget_next,
                actionPending(context, YoMusicService.ACTION_NEXT, 13)
            )

            manager.updateAppWidget(widgetId, views)
        }

        private fun actionPending(context: Context, action: String, reqCode: Int): PendingIntent {
            val intent = Intent(context, YoMusicWidgetProvider::class.java).apply {
                this.action = action
            }
            return PendingIntent.getBroadcast(
                context,
                reqCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}
