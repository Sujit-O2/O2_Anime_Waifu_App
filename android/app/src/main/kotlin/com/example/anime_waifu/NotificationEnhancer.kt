package com.example.anime_waifu

import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.text.SpannableString
import android.text.style.ForegroundColorSpan
import androidx.core.app.NotificationCompat
import android.os.Build

/**
 * Premium notification styles for O2-WAIFU
 * Modern glassmorphic design with iOS-inspired aesthetics
 */
object NotificationEnhancer {

    private fun personaIcon(context: Context): Bitmap {
        val profile = NativeWaifuProfiles.current(context)
        val original = BitmapFactory.decodeResource(context.resources, profile.launcherIcon)
        return createRoundedBitmap(original, 80)
    }

    private fun waifuSmallIcon() = R.drawable.ic_stat_waifu
    
    private fun createRoundedBitmap(bitmap: Bitmap, cornerRadius: Int): Bitmap {
        val output = Bitmap.createBitmap(bitmap.width, bitmap.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(output)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val rect = Rect(0, 0, bitmap.width, bitmap.height)
        val rectF = RectF(rect)
        
        canvas.drawRoundRect(rectF, cornerRadius.toFloat(), cornerRadius.toFloat(), paint)
        paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
        canvas.drawBitmap(bitmap, rect, rect, paint)
        
        return output
    }

    fun createPremiumNotification(
        context: Context,
        channelId: String,
        title: String,
        message: String,
        contentIntent: PendingIntent,
        themeColors: ThemeColorManager.ThemeColors
    ): NotificationCompat.Builder {
        val collapsedView = android.widget.RemoteViews(context.packageName, R.layout.notification_custom)
        val expandedView = android.widget.RemoteViews(context.packageName, R.layout.notification_custom_expanded)
        
        val icon = personaIcon(context)
        val timeStr = java.text.SimpleDateFormat("h:mm a", java.util.Locale.getDefault()).format(java.util.Date())
        
        // Collapsed view
        collapsedView.setImageViewBitmap(R.id.notification_icon, icon)
        collapsedView.setTextViewText(R.id.notification_title, title)
        collapsedView.setTextViewText(R.id.notification_text, message)
        collapsedView.setTextViewText(R.id.notification_time, "now")
        
        // Expanded view
        expandedView.setImageViewBitmap(R.id.notification_icon_large, icon)
        expandedView.setTextViewText(R.id.notification_title_expanded, title)
        expandedView.setTextViewText(R.id.notification_text_expanded, message)
        expandedView.setTextViewText(R.id.notification_time_expanded, timeStr)
        expandedView.setOnClickPendingIntent(R.id.action_reply, contentIntent)
        
        return NotificationCompat.Builder(context, channelId)
            .setSmallIcon(waifuSmallIcon())
            .setCustomContentView(collapsedView)
            .setCustomBigContentView(expandedView)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setContentIntent(contentIntent)
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setDefaults(NotificationCompat.DEFAULT_SOUND or NotificationCompat.DEFAULT_VIBRATE)
            .setLights(themeColors.accentColor, 300, 500)
            .setColor(themeColors.primaryColor)
            .setGroup("waifu_messages")
            .setShowWhen(true)
    }

    fun createInteractiveNotification(
        context: Context,
        channelId: String,
        notificationId: Int,
        title: String,
        message: String,
        actions: List<Pair<String, PendingIntent>> = emptyList(),
        themeColors: ThemeColorManager.ThemeColors
    ): NotificationCompat.Builder {
        val largeIcon = personaIcon(context)

        val builder = NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText(message)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(largeIcon)
            .setColor(themeColors.primaryColor)
            .setColorized(false)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setStyle(NotificationCompat.BigTextStyle()
                .bigText(message)
                .setBigContentTitle(title))
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setShowWhen(true)
            .setGroup("waifu_messages")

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
            .setLargeIcon(personaIcon(context))
            .setOngoing(true)
            .setColor(themeColors.accentColor)
            .setColorized(false)
            .setProgress(100, progress, isIndeterminate)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setShowWhen(true)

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
        return NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText(summary)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(personaIcon(context))
            .setColor(themeColors.primaryColor)
            .setColorized(false)
            .setStyle(NotificationCompat.BigTextStyle()
                .setBigContentTitle(title)
                .bigText(summary))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setShowWhen(true)
            .setGroup("waifu_messages")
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
            .setLargeIcon(personaIcon(context))
            .setColor(themeColors.primaryColor)
            .setColorized(false)
            .setGroup(groupKey)
            .setGroupSummary(isGroupSummary)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setShowWhen(true)
            .setAutoCancel(true)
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
            inboxStyle.setSummaryText("+${messages.size - 5} more")
        }

        return NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText("${messages.size} messages")
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(personaIcon(context))
            .setColor(themeColors.primaryColor)
            .setColorized(false)
            .setStyle(inboxStyle)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setShowWhen(true)
            .setGroup("waifu_messages")
            .setGroupSummary(true)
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
            .setLargeIcon(personaIcon(context))
            .setColor(themeColors.accentColor)
            .setColorized(false)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setVibrate(longArrayOf(0, 200, 150, 200))
            .setLights(themeColors.accentColor, 300, 500)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setShowWhen(true)
            .setGroup("waifu_messages")
            .setStyle(NotificationCompat.BigTextStyle()
                .bigText(message)
                .setBigContentTitle(title))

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
        val styledTitle = SpannableString("💕 $sender").apply {
            setSpan(ForegroundColorSpan(themeColors.accentColor), 0, length, 0)
        }

        val largeIcon = personaIcon(context)
        
        return NotificationCompat.Builder(context, channelId)
            .setContentTitle(styledTitle)
            .setContentText(message)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(largeIcon)
            .setSubText(timestamp)
            .setColor(themeColors.primaryColor)
            .setColorized(false)  // Disable full colorization for cleaner look
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setShowWhen(true)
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
                .setLabel("Reply to your waifu...")
                .build()
        } else {
            null
        }

        val builder = NotificationCompat.Builder(context, channelId)
            .setContentTitle(title)
            .setContentText(message)
            .setSmallIcon(waifuSmallIcon())
            .setLargeIcon(personaIcon(context))
            .setColor(themeColors.primaryColor)
            .setColorized(false)
            .setStyle(NotificationCompat.BigTextStyle()
                .setBigContentTitle(title)
                .bigText(message))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setShowWhen(true)
            .setGroup("waifu_messages")

        if (remoteInput != null) {
            builder.addAction(
                NotificationCompat.Action.Builder(
                    android.R.drawable.sym_action_chat, "💬 Reply", replyAction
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
