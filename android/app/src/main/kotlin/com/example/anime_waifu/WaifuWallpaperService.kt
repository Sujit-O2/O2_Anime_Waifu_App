package com.example.anime_waifu

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.os.Handler
import android.os.Looper
import android.service.wallpaper.WallpaperService
import android.view.MotionEvent
import android.view.SurfaceHolder
import java.util.Random
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.sin

/**
 * FEAT-OS-002 — Dynamic Live Wallpaper Engine.
 *
 * Draws the waifu companion image (bundled as res/drawable-nodpi/waifu_avatar.jpg,
 * converted from assets/img/zero_two/avatar.webp so BitmapFactory can decode it
 * on minSdk 24 — WebP in res/ is only reliably decodable on API 28+) as a
 * gently bobbing cover image, with ambient floating hearts/sparkles and a
 * particle burst on touch.
 */
class WaifuWallpaperService : WallpaperService() {

    override fun onCreateEngine(): Engine = WaifuEngine()

    private inner class WaifuEngine : Engine() {
        private val handler = Handler(Looper.getMainLooper())
        private val random = Random()
        private val particles = mutableListOf<Particle>()
        private val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val avatarPaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val particlePaint = Paint(Paint.ANTI_ALIAS_FLAG)
        private var avatar: Bitmap? = null
        private var width = 0
        private var height = 0
        private var visible = false
        private var frame = 0L

        private data class Particle(
            var x: Float,
            var y: Float,
            var vx: Float,
            var vy: Float,
            var size: Float,
            var alpha: Float,
            var life: Float,
            var maxLife: Float,
            var heart: Boolean
        )

        private val drawRunnable = object : Runnable {
            override fun run() {
                draw()
                if (visible) handler.postDelayed(this, 33L)
            }
        }

        override fun onCreate(surfaceHolder: SurfaceHolder) {
            super.onCreate(surfaceHolder)
            avatar = loadAvatar()
        }

        override fun onSurfaceChanged(
            holder: SurfaceHolder,
            format: Int,
            width: Int,
            height: Int
        ) {
            super.onSurfaceChanged(holder, format, width, height)
            this.width = width
            this.height = height
            seedAmbient()
        }

        override fun onVisibilityChanged(visible: Boolean) {
            this.visible = visible
            if (visible) {
                handler.removeCallbacks(drawRunnable)
                handler.post(drawRunnable)
            } else {
                handler.removeCallbacks(drawRunnable)
            }
        }

        override fun onTouchEvent(event: MotionEvent) {
            super.onTouchEvent(event)
            if (event.action == MotionEvent.ACTION_DOWN && width > 0) {
                burst(event.x, event.y)
                if (!visible) handler.post(drawRunnable)
            }
        }

        override fun onDestroy() {
            super.onDestroy()
            handler.removeCallbacks(drawRunnable)
            avatar?.recycle()
            avatar = null
        }

        private fun loadAvatar(): Bitmap? {
            // JPG decodes on every API level (minSdk 24); the source asset is
            // WebP, so a JPG copy is bundled in res/drawable-nodpi.
            return try {
                BitmapFactory.decodeResource(resources, R.drawable.waifu_avatar)
                    ?: BitmapFactory.decodeResource(resources, R.drawable.zt_bg2)
            } catch (_: Exception) {
                null
            }
        }

        private fun seedAmbient() {
            particles.clear()
            if (width <= 0 || height <= 0) return
            repeat(28) {
                particles.add(
                    Particle(
                        x = random.nextFloat() * width,
                        y = random.nextFloat() * height,
                        vx = (random.nextFloat() - 0.5f) * 0.3f,
                        vy = -(0.3f + random.nextFloat() * 0.8f),
                        size = 4f + random.nextFloat() * 8f,
                        alpha = 0.25f + random.nextFloat() * 0.5f,
                        life = random.nextFloat() * 10f,
                        maxLife = 10f,
                        heart = random.nextBoolean()
                    )
                )
            }
        }

        private fun burst(cx: Float, cy: Float) {
            repeat(18) {
                val angle = random.nextFloat() * Math.PI * 2f
                val speed = 1.5f + random.nextFloat() * 4f
                particles.add(
                    Particle(
                        x = cx,
                        y = cy,
                        vx = cos(angle).toFloat() * speed,
                        vy = sin(angle).toFloat() * speed - 1f,
                        size = 3f + random.nextFloat() * 6f,
                        alpha = 0.9f,
                        life = 0f,
                        maxLife = 1.2f + random.nextFloat(),
                        heart = random.nextBoolean()
                    )
                )
            }
            // Bound the list so a burst storm cannot grow it without limit.
            while (particles.size > 160) particles.removeAt(0)
        }

        private fun draw() {
            val holder = surfaceHolder
            if (!visible || width <= 0 || height <= 0) return
            val canvas: Canvas? = try {
                holder.lockCanvas()
            } catch (_: Exception) {
                null
            } ?: return
            try {
                frame++
                val t = frame * 0.033f
                // Dark vertical gradient background.
                bgPaint.shader = LinearGradient(
                    0f, 0f, 0f, height.toFloat(),
                    Color.rgb(18, 8, 28), Color.rgb(48, 16, 54),
                    Shader.TileMode.CLAMP
                )
                canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), bgPaint)
                drawAvatar(canvas, t)
                updateAndDrawParticles(canvas)
            } finally {
                holder.unlockCanvasAndPost(canvas)
            }
        }

        private fun drawAvatar(canvas: Canvas, t: Float) {
            val bmp = avatar ?: return
            // Cover-fit, with a gentle sine bob.
            val scale = maxOf(
                width.toFloat() / bmp.width,
                height.toFloat() / bmp.height
            )
            val dw = bmp.width * scale
            val dh = bmp.height * scale
            val bob = sin(t.toDouble()).toFloat() * height * 0.008f
            val left = (width - dw) / 2f
            val top = (height - dh) / 2f + bob
            avatarPaint.alpha = 235
            canvas.drawBitmap(
                bmp,
                RectF(0f, 0f, bmp.width.toFloat(), bmp.height.toFloat()),
                RectF(left, top, left + dw, top + dh),
                avatarPaint
            )
            // Subtle dark scrim so particles stay readable over the image.
            avatarPaint.alpha = 40
            avatarPaint.color = Color.BLACK
            canvas.drawRect(0f, 0f, width.toFloat(), height.toFloat(), avatarPaint)
            avatarPaint.color = Color.WHITE
        }

        private fun updateAndDrawParticles(canvas: Canvas) {
            val it = particles.iterator()
            while (it.hasNext()) {
                val p = it.next()
                p.life += 0.033f
                if (p.life >= p.maxLife) {
                    // Ambient particles respawn at the bottom; burst particles die.
                    if (p.maxLife >= 10f) {
                        p.x = random.nextFloat() * width
                        p.y = height.toFloat() + p.size
                        p.life = 0f
                    } else {
                        it.remove()
                        continue
                    }
                }
                p.x += p.vx + sin(p.life * 2f + p.size).toFloat() * 0.3f
                p.y += p.vy
                val fade = 1f - (p.life / p.maxLife)
                val a = (p.alpha * min(1f, fade * 2f)).coerceIn(0f, 1f)
                if (a <= 0.01f) continue
                particlePaint.alpha = (a * 255).toInt()
                particlePaint.color = if (p.heart) Color.rgb(255, 105, 180) else Color.rgb(255, 215, 130)
                if (p.heart) {
                    drawHeart(canvas, p.x, p.y, p.size, particlePaint)
                } else {
                    drawSparkle(canvas, p.x, p.y, p.size, particlePaint)
                }
            }
        }

        private fun drawHeart(canvas: Canvas, cx: Float, cy: Float, s: Float, paint: Paint) {
            val path = Path()
            path.moveTo(cx, cy + s * 0.9f)
            path.cubicTo(cx - s * 1.4f, cy - s * 0.2f, cx - s * 0.6f, cy - s * 1.3f, cx, cy - s * 0.5f)
            path.cubicTo(cx + s * 0.6f, cy - s * 1.3f, cx + s * 1.4f, cy - s * 0.2f, cx, cy + s * 0.9f)
            canvas.drawPath(path, paint)
        }

        private fun drawSparkle(canvas: Canvas, cx: Float, cy: Float, s: Float, paint: Paint) {
            canvas.drawCircle(cx, cy, s * 0.35f, paint)
            val arm = s
            canvas.drawLine(cx - arm, cy, cx + arm, cy, paint)
            canvas.drawLine(cx, cy - arm, cx, cy + arm, paint)
        }
    }
}
