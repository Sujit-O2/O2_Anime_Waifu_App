package com.example.anime_waifu

/**
 * Static bridge for native CallMonitorService ↔ Flutter communication.
 * Set onMissedCall callback from MainActivity.configureFlutterEngine.
 * If the callback is null (Flutter not running), the native service
 * sends a default SMS directly.
 */
object CallMonitorBridge {
    /**
     * Callback for native missed call detection.
     * @return true if the event was dispatched to Flutter, false if Flutter is
     *         not available and the caller should send a fallback SMS.
     */
    var onMissedCall: ((String, Long) -> Boolean)? = null
}
