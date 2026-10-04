import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'dart:async';
import 'package:flutter/material.dart';


class SleepTimerService {
  static const String _sleepKey = 'sleep_timer_enabled_v1';
  static const String _goodnightKey = 'goodnight_message_v1';

  Timer? _timer;
  VoidCallback? _onWake;

  static final SleepTimerService _instance = SleepTimerService._();
  factory SleepTimerService() => _instance;
  SleepTimerService._();

  bool get isEnabled => // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getBool(_sleepKey) ?? false;
  
  Future<void> setEnabled(bool enabled) async {
    await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setBool(_sleepKey, enabled);
  }

  String get goodnightMessage => // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.getString(_goodnightKey) ?? 
      "Sweet dreams, my love. I'll be here when you wake up. 🌙💕";

  Future<void> setGoodnightMessage(String message) async {
    await // TODO(Architecture): Migrate PrefsCache.instance to DI
PrefsCache.instance.setString(_goodnightKey, message);
  }

  void startSleepTimer({Duration duration = const Duration(minutes: 30), VoidCallback? onWake}) {
    _timer?.cancel();
    _onWake = onWake;
    _timer = Timer(duration, () {
      _timer?.cancel();
      _onWake?.call();
    });
  }

  void cancelSleepTimer() {
    _timer?.cancel();
    _timer = null;
    _onWake = null;
  }

  bool get isActive => _timer?.isActive ?? false;
}