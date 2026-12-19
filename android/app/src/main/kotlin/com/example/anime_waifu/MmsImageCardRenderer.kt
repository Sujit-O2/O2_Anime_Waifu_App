package com.example.anime_waifu

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader

/** Creates the colorful image card attached to the MMS fallback. */
object MmsImageCardRenderer {
    private data class Style(val start: Int, val end: Int, val emoji: String)

    private val styles = mapOf(
        "balanced" to Style(0xFFFF79A8.toInt(), 0xFFFFC0D4.toInt(), "💗  ✨"),
        "warm" to Style(0xFFE895D8.toInt(), 0xFFFFC5D7.toInt(), "🌸  💫"),
        "professional" to Style(0xFF6996C8.toInt(), 0xFFB8D8F1.toInt(), ""),
        "callback_soon" to Style(0xFF5EB5D6.toInt(), 0xFF9BE6DB.toInt(), "📞  😊"),
        "ask_to_text" to Style(0xFFF18D7D.toInt(), 0xFFFFD1A8.toInt(), "💌  🌷"),
        "urgent" to Style(0xFFFFBE55.toInt(), 0xFFFFE6A1.toInt(), "☀️  💛"),
        "apology" to Style(0xFFE98A91.toInt(), 0xFFFFC9C5.toInt(), "🥺  💐"),
        "short" to Style(0xFF9B8BE8.toInt(), 0xFFD8C8FF.toInt(), "✨"),
        "light_humor" to Style(0xFFFF9C64.toInt(), 0xFFFFD09A.toInt(), "😅  📞"),
        "busy_polite" to Style(0xFF55BCA7.toInt(), 0xFFB5E7D2.toInt(), "👋  🙂"),
        "no_time_promise" to Style(0xFF80B8A2.toInt(), 0xFFC7E9D1.toInt(), "💛"),
        "details" to Style(0xFFAD83E8.toInt(), 0xFFE1B6F4.toInt(), "✨  🌷"),
    )

    fun render(context: Context, message: String, templateId: String): Bitmap {
        val width = 900
        val height = 1120
        val profile = NativeWaifuProfiles.current(context)
        val style = styles[templateId] ?: styles.getValue("balanced")
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val background = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f,
                0f,
                width.toFloat(),
                height.toFloat(),
                style.start,
                style.end,
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), background)

        val decoration = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0x44FFFFFF }
        canvas.drawCircle(780f, 120f, 150f, decoration)
        canvas.drawCircle(100f, 960f, 190f, decoration)

        val cardPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFFFDFBFF.toInt() }
        canvas.drawRoundRect(RectF(56f, 190f, 844f, 930f), 48f, 48f, cardPaint)

        val avatar = runCatching {
            context.assets.open(profile.avatarAsset).use { BitmapFactory.decodeStream(it) }
        }.getOrNull()
        if (avatar != null) {
            val centerX = width / 2f
            val centerY = 190f
            val radius = 92f
            val ringPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFFFFFFFF.toInt() }
            canvas.drawCircle(centerX, centerY, radius + 8f, ringPaint)
            canvas.save()
            canvas.clipPath(
                Path().apply { addCircle(centerX, centerY, radius, Path.Direction.CW) },
            )
            canvas.drawBitmap(
                avatar,
                Rect(0, 0, avatar.width, avatar.height),
                RectF(centerX - radius, centerY - radius, centerX + radius, centerY + radius),
                Paint(Paint.ANTI_ALIAS_FLAG),
            )
            canvas.restore()
        }

        if (style.emoji.isNotBlank()) {
            val emojiPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = 0xFF4C4050.toInt()
                textSize = 82f
                textAlign = Paint.Align.CENTER
            }
            canvas.drawText(style.emoji, width / 2f, 330f, emojiPaint)
        }

        val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFF302B35.toInt()
            textSize = 52f
            textAlign = Paint.Align.CENTER
        }
        val maxWidth = 660f
        val lines = wrap(message.trim(), textPaint, maxWidth).take(8)
        val lineHeight = 72f
        val textBlockHeight = lines.size * lineHeight
        var baseline = 580f - textBlockHeight / 2f + lineHeight
        for (line in lines) {
            canvas.drawText(line, width / 2f, baseline, textPaint)
            baseline += lineHeight
        }

        val footerPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = 0xFF756B7D.toInt()
            textSize = 29f
            textAlign = Paint.Align.CENTER
        }
        val footer = profile.name.trim().let { if (it.isEmpty()) "a little note for you" else "from $it" }
        canvas.drawText(footer, width / 2f, 1050f, footerPaint)
        return bitmap
    }

    private fun wrap(text: String, paint: Paint, maxWidth: Float): List<String> {
        val lines = mutableListOf<String>()
        var line = StringBuilder()
        for (word in text.split(Regex("\\s+"))) {
            val candidate = if (line.isEmpty()) word else "$line $word"
            if (line.isNotEmpty() && paint.measureText(candidate) > maxWidth) {
                lines.add(line.toString())
                line = StringBuilder(word)
            } else {
                line = StringBuilder(candidate)
            }
        }
        if (line.isNotEmpty()) lines.add(line.toString())
        return lines
    }
}
