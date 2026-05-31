package com.example.anime_waifu

import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.text.SpannableString
import android.text.style.ForegroundColorSpan
import androidx.core.app.NotificationCompat
import android.os.Build

/**
 * Professional notification styles for O2-WAIFU
 * Uses app icons, theme colors, BigPicture styles, and rich layouts
 */
object NotificationEnhancer {

    private fun appIcon(context: Context) =
        BitmapFactory.decodeResource(context.resources, R.mipmap.ic_launcher)

    private fun waifuSmallIcon() = R.drawable.ic_stat_waifu

    fun createInteractiveNotification(
        context: Context,
        channelId: String,
        notificationId: Int,
        title: String,
        message: String,
        actions: List<Pair<String, PendingIntent>> = emptyList(),
        themeColors: ThemeColorManager.ThemeColors
    ): NotificationCompat.Builder {
        val largeIcon = appIcon(context)

        val builder = NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText(message)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(largeIcon)
            .setColor(themeColors.primaryColor)
            .setColorized(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setStyle(NotificationCompat.BigTextStyle()
                .bigText(message)
                .setBigContentTitle(title))
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)

        for ((actionLabel, pendingIntent) in actions) {
            builder.addAction(0, actionLabel, pendingIntent)
        }

        return builder
    }

    fun createProgressNotification(
        context: Context,
        channelId: String,
        title: String,
        progress: Int,
        isIndeterminate: Boolean = false,
        themeColors: ThemeColorManager.ThemeColors,
        cancelIntent: PendingIntent? = null
    ): NotificationCompat.Builder {
        val builder = NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText("$progress% complete")
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(appIcon(context))
            .setOngoing(true)
            .setColor(themeColors.accentColor)
            .setColorized(true)
            .setProgress(100, progress, isIndeterminate)
            .setPriority(NotificationCompat.PRIORITY_LOW)

        if (cancelIntent != null) {
            builder.addAction(0, "Cancel", cancelIntent)
        }

        return builder
    }

    fun createBigPictureNotification(
        context: Context,
        channelId: String,
        title: String,
        summary: String,
        themeColors: ThemeColorManager.ThemeColors
    ): NotificationCompat.Builder {
        val largeTitle = SpannableString(title).apply {
            setSpan(ForegroundColorSpan(themeColors.accentColor), 0, title.length, 0)
        }

        return NotificationCompat.Builder(context, channelId)
            .setContentTitle(largeTitle)
            .setContentText(summary)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(appIcon(context))
            .setColor(themeColors.primaryColor)
            .setColorized(true)
            .setStyle(NotificationCompat.BigTextStyle()
                .setBigContentTitle(title)
                .bigText(summary))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
    }

    fun createGroupedNotification(
        context: Context,
        channelId: String,
        title: String,
        message: String,
        groupKey: String,
        themeColors: ThemeColorManager.ThemeColors,
        isGroupSummary: Boolean = false
    ): NotificationCompat.Builder {
        return NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText(message)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(appIcon(context))
            .setColor(themeColors.accentColor)
            .setColorized(true)
            .setGroup(groupKey)
            .setGroupSummary(isGroupSummary)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
    }

    fun createInboxNotification(
        context: Context,
        channelId: String,
        title: String,
        messages: List<String>,
        themeColors: ThemeColorManager.ThemeColors
    ): NotificationCompat.Builder {
        val inboxStyle = NotificationCompat.InboxStyle()
            .setBigContentTitle(title)

        for (message in messages.take(5)) {
            inboxStyle.addLine(message)
        }

        if (messages.size > 5) {
            inboxStyle.setSummaryText("+${messages.size - 5} more messages")
        }

        return NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText("${messages.size} messages")
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(appIcon(context))
            .setColor(themeColors.primaryColor)
            .setColorized(true)
            .setStyle(inboxStyle)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
    }

    fun createHeadsUpNotification(
        context: Context,
        channelId: String,
        title: String,
        message: String,
        fullScreenIntent: PendingIntent? = null,
        themeColors: ThemeColorManager.ThemeColors
    ): NotificationCompat.Builder {
        val builder = NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText(message)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(appIcon(context))
            .setColor(themeColors.accentColor)
            .setColorized(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setVibrate(longArrayOf(0, 250, 250, 250))
            .setLights(themeColors.accentColor, 100, 100)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)

        if (fullScreenIntent != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            builder.setFullScreenIntent(fullScreenIntent, true)
        }

        return builder
    }

    fun createMessageNotification(
        context: Context,
        channelId: String,
        sender: String,
        message: String,
        timestamp: String,
        themeColors: ThemeColorManager.ThemeColors
    ): NotificationCompat.Builder {
        val styledTitle = SpannableString(sender).apply {
            setSpan(ForegroundColorSpan(themeColors.accentColor), 0, sender.length, 0)
        }

        return NotificationCompat.Builder(context, channelId)
            .setContentTitle(styledTitle)
            .setContentText(message)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(appIcon(context))
            .setSubText(timestamp)
            .setColor(themeColors.primaryColor)
            .setColorized(true)
            .setStyle(NotificationCompat.BigTextStyle()
                .setBigContentTitle(sender)
                .bigText(message))
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
    }

    fun createReplyableNotification(
        context: Context,
        channelId: String,
        title: String,
        message: String,
        replyAction: PendingIntent,
        themeColors: ThemeColorManager.ThemeColors
    ): NotificationCompat.Builder {
        val remoteInput = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            androidx.core.app.RemoteInput.Builder("quick_reply")
                .setLabel("Reply...")
                .build()
        } else {
            null
        }

        val builder = NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText(message)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(appIcon(context))
            .setColor(themeColors.accentColor)
            .setColorized(true)
            .setStyle(NotificationCompat.BigTextStyle()
                .setBigContentTitle(title)
                .bigText(message))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)

        if (remoteInput != null) {
            builder.addAction(
                NotificationCompat.Action.Builder(
                    0, "Reply", replyAction
                ).addRemoteInput(remoteInput).build()
            )
        }

        return builder
    }

    fun createThemedAction(
        iconRes: Int,
        title: String,
        pendingIntent: PendingIntent
    ): NotificationCompat.Action {
        return NotificationCompat.Action.Builder(iconRes, title, pendingIntent).build()
    }

    fun updateNotification(
        context: Context,
        notificationManager: NotificationManager,
        notificationId: Int,
        builder: NotificationCompat.Builder
    ) {
        notificationManager.notify(notificationId, builder.build())
    }
}
