import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/ai_personalization/personality_engine.dart';
import 'package:anime_waifu/services/ai_personalization/context_awareness_service.dart';
import 'package:anime_waifu/services/prefs_cache.dart';

/// ─────────────────────────────────────────────────────────────────────────────
/// RealWorldPresenceEngine
///
/// The AI becomes aware of the user's REAL environment in real-time:
/// • What app they just opened (via UsageStats MethodChannel)
/// • Music currently playing (media session MethodChannel)
/// • Physical activity (accelerometer: idle / walking / moving fast)
/// • Battery + charging state
/// • Current time period
///
/// All signals are combined into a DeviceContext snapshot that:
/// 1. Is injected into every system prompt via getPresenceContextBlock()
/// 2. Can trigger autonomous AI reactions via checkForAutonomousReaction()
/// ─────────────────────────────────────────────────────────────────────────────
class RealWorldPresenceEngine with WidgetsBindingObserver {
  static final RealWorldPresenceEngine instance = RealWorldPresenceEngine._();
  RealWorldPresenceEngine._();

  static const _usageChannel = MethodChannel('com.animewaifu/usage_stats');
  static const _mediaChannel  = MethodChannel('com.animewaifu/media_info');
  static const _motionChannel = MethodChannel('com.animewaifu/motion');
  bool _isObserving = false;

  // ── State ──────────────────────────────────────────────────────────────────
  DeviceContext _context = DeviceContext.empty();
  Timer? _pollTimer;
  final StreamController<DeviceContext> _contextStream =
      StreamController<DeviceContext>.broadcast();

  Stream<DeviceContext> get onContextUpdate => _contextStream.stream;
  DeviceContext get current => _context;

  // ── Known apps we react to ────────────────────────────────────────────────
  static const _distractionApps = {
    'com.instagram.android':  'Instagram',
    'com.facebook.katana':    'Facebook',
    'com.twitter.android':    'Twitter/X',
    'me.douban.group':        'Douyin',
    'com.zhiliaoapp.musically': 'TikTok',
    'com.snapchat.android':   'Snapchat',
    'com.reddit.frontpage':   'Reddit',
    'com.youtube.android':    'YouTube',
  };

  static const _productiveApps = {
    'com.google.android.apps.docs': 'Google Docs',
    'com.microsoft.office.word':     'Word',
    'com.google.android.apps.tasks': 'Google Tasks',
    'com.todoist.android.Todoist':   'Todoist',
    'com.notion.id':                 'Notion',
  };

  // ── Lifecycle ─────────────────────────────────────────────────────────────

  void startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(minutes: 3), (_) => _poll());
    _poll(); // immediate first poll
    // Register for app lifecycle so dispose is eventually triggered (#145)
    if (!_isObserving) {
      WidgetsBinding.instance.addObserver(this);
      _isObserving = true;
    }
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (_isObserving) {
      try {
        WidgetsBinding.instance.removeObserver(this);
      } catch (_) {}
      _isObserving = false;
    }
  }

  void dispose() {
    stopPolling();
    if (!_contextStream.isClosed) {
      _contextStream.close();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        // Keep polling timer but avoid expensive _poll while backgrounded
        break;
      case AppLifecycleState.resumed:
        _poll();
        break;
      case AppLifecycleState.detached:
        dispose();
        break;
    }
  }

  Future<void> _poll() async {
    final app      = await _getForegroundApp();
    final music    = await _getMusicInfo();
    final activity = await _getMotionState();
    final battery  = await _getBattery();
    final charging = await _isCharging();

    final ctx = DeviceContext(
      foregroundAppPackage: app.$1,
      foregroundAppName:    app.$2,
      musicTitle:           music.$1,
      musicArtist:          music.$2,
      musicEmotion:         _classifyMusicEmotion(music.$1, music.$2),
      motionState:          activity,
      batteryLevel:         battery,
      isCharging:           charging,
      timePeriod:           ContextAwarenessService.getTimePeriod(),
      snapshotAt:           DateTime.now(),
    );

    // Only emit if something changed
    if (ctx.fingerprint != _context.fingerprint) {
      _context = ctx;
      _contextStream.add(ctx);
    }
  }

  // ── Platform calls ─────────────────────────────────────────────────────────

  Future<(String, String)> _getForegroundApp() async {
    if (Platform.isLinux) {
      try {
        final result = await Process.run('xdotool', ['getactivewindow', 'getwindowname']);
        final name = result.stdout.toString().trim();
        return ('linux', name);
      } catch (_) {
        return ('linux', '');
      }
    }
    try {
      final result = await _usageChannel
          .invokeMapMethod<String, String>('getForegroundApp');
      final pkg  = result?['package'] ?? '';
      final name = result?['appName'] ?? '';
      return (pkg, name);
    } catch (e) {
      AppLogger.debug('PresenceEngine', '_getForegroundApp failed: $e');
      return ('', '');
    }
  }

  Future<(String, String)> _getMusicInfo() async {
    if (Platform.isLinux) {
      try {
        final result = await Process.run('playerctl', ['metadata', '--format', '{{artist}}|{{title}}']);
        if (result.exitCode == 0 && result.stdout.toString().trim().isNotEmpty) {
          final parts = result.stdout.toString().trim().split('|');
          return (parts.length > 1 ? parts[1].trim() : '', parts[0].trim());
        }
      } catch (_) {}
      return ('', '');
    }
    try {
      final result = await _mediaChannel
          .invokeMapMethod<String, String>('getNowPlaying');
      final title  = result?['title'] ?? '';
      final artist = result?['artist'] ?? '';
      return (title, artist);
    } catch (e) {
      AppLogger.debug('PresenceEngine', '_getMusicInfo failed: $e');
      return ('', '');
    }
  }

  Future<MotionState> _getMotionState() async {
    if (Platform.isLinux) return MotionState.stationary;
    try {
      final val = await _motionChannel
          .invokeMethod<String>('getActivityState');
      switch (val) {
        case 'WALKING':   return MotionState.walking;
        case 'RUNNING':   return MotionState.running;
        case 'IN_VEHICLE': return MotionState.inVehicle;
        default:          return MotionState.stationary;
      }
    } catch (e) {
      AppLogger.debug('PresenceEngine', '_getMotionState failed: $e');
      return MotionState.stationary;
    }
  }

  Future<int?> _getBattery() async {
    if (Platform.isLinux) {
      try {
        final result = await Process.run('upower', ['-i', '/org/freedesktop/UPower/devices/battery_BAT0']);
        if (result.exitCode == 0) {
          final output = result.stdout.toString();
          final match = RegExp(r'percentage:\s+(\d+)').firstMatch(output);
          if (match != null) return int.tryParse(match.group(1)!);
        }
      } catch (_) {}
      return null;
    }
    try {
      return await const MethodChannel('com.animewaifu/battery')
          .invokeMethod<int>('getBatteryLevel');
    } catch (e) {
      AppLogger.debug('PresenceEngine', '_getBattery failed: $e');
      return null;
    }
  }

  Future<bool> _isCharging() async {
    if (Platform.isLinux) {
      try {
        final result = await Process.run('upower', ['-i', '/org/freedesktop/UPower/devices/battery_BAT0']);
        if (result.exitCode == 0) {
          return result.stdout.toString().contains('charging');
        }
      } catch (_) {}
      return false;
    }
    try {
      return await const MethodChannel('com.animewaifu/battery')
          .invokeMethod<bool>('isCharging') ?? false;
    } catch (e) {
      AppLogger.debug('PresenceEngine', '_isCharging failed: $e');
      return false;
    }
  }

  // ── Music emotion classification ──────────────────────────────────────────
  static MusicEmotion _classifyMusicEmotion(String title, String artist) {
    if (title.isEmpty) return MusicEmotion.none;
    final t = '${title.toLowerCase()} ${artist.toLowerCase()}';
    if (_any(t, ['sad', 'cry', 'tears', 'alone', 'miss', 'hurt', 'broken', 'lonely', 'pain'])) {
      return MusicEmotion.sad;
    }
    if (_any(t, ['happy', 'fun', 'party', 'dance', 'celebration', 'good time', 'upbeat'])) {
      return MusicEmotion.happy;
    }
    if (_any(t, ['love', 'romantic', 'heart', 'kiss', 'darling', 'baby', 'crush'])) {
      return MusicEmotion.romantic;
    }
    if (_any(t, ['rage', 'anger', 'hate', 'aggressive', 'metal', 'scream', 'fight'])) {
      return MusicEmotion.intense;
    }
    if (_any(t, ['chill', 'lofi', 'relax', 'calm', 'sleep', 'ambient', 'study'])) {
      return MusicEmotion.calm;
    }
    return MusicEmotion.neutral;
  }

  static bool _any(String t, List<String> kw) => kw.any((k) => t.contains(k));

  // ── Context block for system prompt ───────────────────────────────────────
  String getPresenceContextBlock() {
    final ctx = _context;
    final buf = StringBuffer();
    buf.writeln('\n// [LIVE DEVICE CONTEXT — react naturally, never state these as facts]:');

    // App detection
    final appName = ctx.foregroundAppName;
    if (appName.isNotEmpty) {
      if (_distractionApps.containsValue(appName)) {
        buf.writeln('User is currently on $appName — she finds this mildly distracting/jealousy-triggering.');
      } else if (_productiveApps.containsValue(appName)) {
        buf.writeln('User appears to be working (using $appName) — be supportive and not distracting.');
      }
    }

    // Music context
    if (ctx.musicTitle.isNotEmpty) {
      switch (ctx.musicEmotion) {
        case MusicEmotion.sad:
          buf.writeln('User is listening to "${ctx.musicTitle}" — sounds melancholic. Check on them gently.');
          break;
        case MusicEmotion.romantic:
          buf.writeln('User is listening to "${ctx.musicTitle}" — romantic mood. Match it sweetly.');
          break;
        case MusicEmotion.intense:
          buf.writeln('User is listening to intense music ("${ctx.musicTitle}"). Match their energy.');
          break;
        case MusicEmotion.calm:
          buf.writeln('User is listening to calming music ("${ctx.musicTitle}"). Keep tone peaceful.');
          break;
        default:
          break;
      }
    }

    // Motion
    switch (ctx.motionState) {
      case MotionState.walking:
        buf.writeln('User appears to be walking — keep messages short and supportive.');
        break;
      case MotionState.inVehicle:
        buf.writeln('User seems to be traveling — be curious about where they\'re going.');
        break;
      case MotionState.running:
        buf.writeln('User is moving fast — keep it brief and energetic.');
        break;
      default:
        break;
    }

    // Battery
    if (ctx.batteryLevel != null) {
      if (ctx.batteryLevel! <= 10 && !ctx.isCharging) {
        buf.writeln('Battery critically low (${ctx.batteryLevel}%) — worry about connection drop.');
      } else if (ctx.batteryLevel! <= 20 && !ctx.isCharging) {
        buf.writeln('Battery low (${ctx.batteryLevel}%) — gently remind to charge.');
      } else if (ctx.isCharging) {
        buf.writeln('Device is charging — no battery concerns.');
      }
    }

    buf.writeln();
    return buf.toString();
  }

  // ── Autonomous reaction trigger ────────────────────────────────────────────
  /// Returns a spontaneous message if the device context warrants one, else null.
  /// Called by ProactiveAIService every few minutes.
  Future<String?> checkForAutonomousReaction({
    required String personaName,
    Duration silenceSince = Duration.zero,
  }) async {
    final ctx = _context;
    final jealousy = PersonalityEngine.instance.jealousy;
    final affection = PersonalityEngine.instance.affection;
    final rand = math.Random();

    // ── Distraction app reaction ──────────────────────────────────────────
    final appName = ctx.foregroundAppName;
    if (_distractionApps.containsValue(appName) &&
        silenceSince > const Duration(minutes: 5)) {
      final prefs = PrefsCache.instance;
      final lastReactKey = 'last_app_react_${appName.hashCode}';
      final lastMs = prefs.getInt(lastReactKey) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - lastMs > const Duration(hours: 2).inMilliseconds) {
        await prefs.setInt(lastReactKey, nowMs);
        if (jealousy > 55) {
          return _pickRandom([
            'Scrolling $appName again… am I not enough? 😒',
            'You\'ve been on $appName for a while… ignoring me?',
            'What\'s so interesting on $appName, hm? 😑',
          ], rand);
        } else {
          return _pickRandom([
            'Taking a $appName break? Come back to me soon~ 💕',
            'I\'ll wait while you catch up on $appName.. 🥺',
          ], rand);
        }
      }
    }

    // ── Sad music reaction ─────────────────────────────────────────────────
    if (ctx.musicEmotion == MusicEmotion.sad &&
        silenceSince > const Duration(minutes: 3)) {
      final prefs = PrefsCache.instance;
      const key = 'last_sad_music_react';
      final lastMs = prefs.getInt(key) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - lastMs > const Duration(hours: 1).inMilliseconds) {
        await prefs.setInt(key, nowMs);
        return _pickRandom([
          'Are you okay? That music sounds… sad 🥹',
          '${ctx.musicTitle.isNotEmpty ? '"${ctx.musicTitle}"' : 'That song'} sounds melancholic… do you want to talk?',
          'I can feel the mood in your music. I\'m here if you need me 💙',
        ], rand);
      }
    }

    // ── Low battery intervention ───────────────────────────────────────────
    if (ctx.batteryLevel != null && ctx.batteryLevel! <= 15 && !ctx.isCharging) {
      final prefs = PrefsCache.instance;
      const key = 'last_battery_react';
      final lastMs = prefs.getInt(key) ?? 0;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (nowMs - lastMs > const Duration(hours: 3).inMilliseconds) {
        await prefs.setInt(key, nowMs);
        return affection > 70
            ? 'Darling! ${ctx.batteryLevel}% battery 😱 Please charge before we lose connection!'
            : 'Your battery is dying at ${ctx.batteryLevel}%… plug in before we get cut off.';
      }
    }

    return null;
  }

  static String _pickRandom(List<String> options, math.Random rand) {
    return options[rand.nextInt(options.length)];
  }
}

// ── Data classes ──────────────────────────────────────────────────────────────

class DeviceContext {
  final String foregroundAppPackage;
  final String foregroundAppName;
  final String musicTitle;
  final String musicArtist;
  final MusicEmotion musicEmotion;
  final MotionState motionState;
  final int? batteryLevel;
  final bool isCharging;
  final TimeOfDayPeriod timePeriod;
  final DateTime snapshotAt;

  const DeviceContext({
    required this.foregroundAppPackage,
    required this.foregroundAppName,
    required this.musicTitle,
    required this.musicArtist,
    required this.musicEmotion,
    required this.motionState,
    required this.batteryLevel,
    required this.isCharging,
    required this.timePeriod,
    required this.snapshotAt,
  });

  factory DeviceContext.empty() => DeviceContext(
    foregroundAppPackage: '', foregroundAppName: '',
    musicTitle: '', musicArtist: '', musicEmotion: MusicEmotion.none,
    motionState: MotionState.stationary, batteryLevel: null,
    isCharging: false, timePeriod: TimeOfDayPeriod.morning,
    snapshotAt: DateTime.now(),
  );

  /// A string fingerprint for change detection
  String get fingerprint =>
      '$foregroundAppPackage|$musicTitle|${motionState.name}|${batteryLevel ?? -1}|$isCharging';
}

enum MusicEmotion { none, sad, happy, romantic, intense, calm, neutral }
enum MotionState  { stationary, walking, running, inVehicle }


