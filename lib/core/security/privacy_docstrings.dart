/// Privacy and Permission Flows Audit Documentation
///
/// This file outlines the privacy policies, data governance, and permission
/// workflows implemented across the application, with particular emphasis on
/// sensitive device capabilities such as microphone access, speech recognition,
/// and local data retention.
///
/// 1. Microphone Access & Voice Processing
/// - Purpose: Microphone access is strictly used to capture user voice input
///   during real-time conversations with the virtual companion (STT/speech-to-text).
/// - Request Flow: The application requests runtime microphone permission only
///   when the user explicitly taps the voice interaction/call button or activates
///   voice input mode.
/// - Data Handling:
///   * Audio data stream is either processed locally on-device or streamed via
///     secure TLS connections directly to the designated AI/STT endpoints.
///   * Raw audio waveforms are never permanently stored on external servers
///     or used for ad tracking/profiling.
///   * When voice input ends, the audio stream and capture hardware are
///     immediately released and disposed.
///
/// 2. Audio & Media Permissions
/// - Output: Speaker audio playback permissions are utilized solely to output
///   synthesized speech (TTS) and application sound effects.
/// - Storage/Cache: Cached audio responses (TTS output clips) are kept in
///   ephemeral application storage and purged periodically or upon session termination.
///
/// 3. User Data & Telemetry
/// - Conversation transcripts and memory profiles are stored in secure local
///   storage or encrypted client state.
/// - Users maintain control over their conversational history and may clear
///   memory and interaction logs at any time via settings.
///
/// Compliance:
/// - Satisfies Play Store / App Store requirements for explicit permission prompts,
///   prominent disclosure, and minimal privilege access.
library;
