package com.example.anime_waifu

import android.content.Context

/**
 * Native counterpart to Flutter's WaifuProfiles.
 *
 * Android components (the overlay and notifications) can run while Flutter is
 * paused, so they read the canonical profile id persisted by
 * WaifuProfileApplier instead of keeping Zero Two as a fallback identity.
 */
data class NativeWaifuProfile(
    val id: String,
    val name: String,
    val accentColor: Int,
    val primaryColor: Int,
    val launcherIcon: Int,
    val avatarAsset: String,
    val overlayHint: String,
)

object NativeWaifuProfiles {
    private const val PREFS_NAME = "FlutterSharedPreferences"
    private const val SELECTED_PERSONA_KEY = "flutter.selected_persona_v1"

    fun current(context: Context): NativeWaifuProfile {
        val raw = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .getString(SELECTED_PERSONA_KEY, "zero_two")
        return forId(raw)
    }

    fun forId(rawId: String?): NativeWaifuProfile = when (normalize(rawId)) {
        "rem" -> NativeWaifuProfile(
            id = "rem",
            name = "Rem",
            accentColor = 0xFF7DD8FF.toInt(),
            primaryColor = 0xFF276C9B.toInt(),
            launcherIcon = R.mipmap.ic_launcher_rem,
            avatarAsset = "flutter_assets/assets/img/rem/avatar.webp",
            overlayHint = "Ask Rem anything...",
        )
        "celty" -> NativeWaifuProfile(
            id = "celty",
            name = "Celty Sturluson",
            accentColor = 0xFF00E5FF.toInt(),
            primaryColor = 0xFF006064.toInt(),
            launcherIcon = R.mipmap.ic_launcher_celty,
            avatarAsset = "flutter_assets/assets/img/celty/avatar.webp",
            overlayHint = "Ask Celty anything...",
        )
        "mikasa" -> NativeWaifuProfile(
            id = "mikasa",
            name = "Mikasa Ackerman",
            accentColor = 0xFFFF6D00.toInt(),
            primaryColor = 0xFF8E2400.toInt(),
            launcherIcon = R.mipmap.ic_launcher_mikasa,
            avatarAsset = "flutter_assets/assets/img/mikasa/avatar.webp",
            overlayHint = "Ask Mikasa anything...",
        )
        else -> NativeWaifuProfile(
            id = "zero_two",
            name = "Zero Two",
            accentColor = 0xFFFF1744.toInt(),
            primaryColor = 0xFFB0003A.toInt(),
            launcherIcon = R.mipmap.ic_launcher_zero_two,
            avatarAsset = "flutter_assets/assets/img/zero_two/avatar.webp",
            overlayHint = "Ask Zero Two anything...",
        )
    }

    private fun normalize(rawId: String?): String = rawId.orEmpty().trim()
        .lowercase()
        .replace(' ', '_')
        .let {
            when (it) {
                "", "default", "zero_two", "zero-2", "zerotwo" -> "zero_two"
                "rem" -> "rem"
                "celty", "celty_sturluson" -> "celty"
                "mikasa", "mikasa_ackerman" -> "mikasa"
                else -> "zero_two"
            }
        }
}
