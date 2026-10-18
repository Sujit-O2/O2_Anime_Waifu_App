import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/screens/chat/chat_orchestrators.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ChatVoiceWakeCoordinator', () {
    test('initializes with default state', () {
      final coordinator = ChatVoiceWakeCoordinator(initialEnabled: true);
      expect(coordinator.isEnabled, isTrue);
      expect(coordinator.isReady, isFalse);
      expect(coordinator.isInitInProgress, isFalse);
      expect(coordinator.isStrictMode, isFalse);
      expect(coordinator.lastDetectionTime, isNull);
    });

    test('toggles enabled status and handles stop on disable', () async {
      final coordinator = ChatVoiceWakeCoordinator(initialEnabled: true);
      final next = await coordinator.toggleEnabled();
      expect(next, isFalse);
      expect(coordinator.isEnabled, isFalse);
      expect(coordinator.isReady, isFalse);

      final reEnabled = await coordinator.toggleEnabled();
      expect(reEnabled, isTrue);
      expect(coordinator.isEnabled, isTrue);
    });

    test('skips initialization when disabled or missing mic permission', () async {
      final coordinator = ChatVoiceWakeCoordinator(initialEnabled: false);
      final success = await coordinator.initialize(
        onDetected: (_) {},
        hasMicrophonePermission: true,
      );
      expect(success, isFalse);

      final coordinatorNoMic = ChatVoiceWakeCoordinator(initialEnabled: true);
      final noMicSuccess = await coordinatorNoMic.initialize(
        onDetected: (_) {},
        hasMicrophonePermission: false,
      );
      expect(noMicSuccess, isFalse);
    });

    test('updates strict mode and configuration without throwing', () {
      final coordinator = ChatVoiceWakeCoordinator(initialEnabled: true);
      coordinator.setStrictMode(true);
      expect(coordinator.isStrictMode, isTrue);
      coordinator.configureAccessKey('test_key');
    });

    test('dispose cleans up ready state safely', () async {
      final coordinator = ChatVoiceWakeCoordinator(initialEnabled: true);
      await coordinator.dispose();
      expect(coordinator.isReady, isFalse);
    });
  });

  group('ChatAssistantModeCoordinator', () {
    test('initializes with correct enabled state', () {
      final coordinator = ChatAssistantModeCoordinator(initialEnabled: false);
      expect(coordinator.isEnabled, isFalse);
    });

    test('toggles assistant mode with permission check', () async {
      final coordinator = ChatAssistantModeCoordinator(initialEnabled: false);

      // Denied permission returns false
      var result = await coordinator.toggleAssistantMode(
        requestPermissions: () async => false,
      );
      expect(result, isFalse);
      expect(coordinator.isEnabled, isFalse);

      // Granted permission turns assistant mode on
      result = await coordinator.toggleAssistantMode(
        requestPermissions: () async => true,
      );
      expect(result, isTrue);
      expect(coordinator.isEnabled, isTrue);

      // Toggling again turns it off
      result = await coordinator.toggleAssistantMode();
      expect(result, isFalse);
      expect(coordinator.isEnabled, isFalse);
    });

    test('service invocation guards work safely without channel exceptions', () async {
      final coordinator = ChatAssistantModeCoordinator(initialEnabled: true);
      await coordinator.startService(apiKey: 'key', model: 'model');
      await coordinator.setProactiveMode(true);
      await coordinator.setWakeMode(true);
      await coordinator.stopService();
      await coordinator.bringToFront();
      final shown = await coordinator.showAssistantOverlay();
      expect(shown, isFalse); // No native host in unit test
    });
  });

  group('ChatProactiveEngagementCoordinator', () {
    test('correctly identifies overnight quiet hours', () {
      final coordinator = ChatProactiveEngagementCoordinator(
        quietHoursStartHour: 23,
        quietHoursEndHour: 7,
      );

      final nightTime = DateTime(2026, 10, 18, 23, 30);
      expect(coordinator.isQuietHours(nightTime), isTrue);

      final earlyMorning = DateTime(2026, 10, 18, 4, 15);
      expect(coordinator.isQuietHours(earlyMorning), isTrue);

      final afternoon = DateTime(2026, 10, 18, 14, 0);
      expect(coordinator.isQuietHours(afternoon), isFalse);
    });

    test('evaluates check-in triggering based on idle duration', () {
      final baseTime = DateTime(2026, 10, 18, 12, 0);
      final coordinator = ChatProactiveEngagementCoordinator(
        initialEnabled: true,
        checkInInterval: const Duration(minutes: 30),
        quietHoursStartHour: 23,
        quietHoursEndHour: 7,
        now: baseTime,
      );

      // 10 minutes later -> idle too short
      expect(
        coordinator.shouldTriggerCheckIn(
          now: baseTime.add(const Duration(minutes: 10)),
        ),
        isFalse,
      );

      // 35 minutes later -> idle reached
      expect(
        coordinator.shouldTriggerCheckIn(
          now: baseTime.add(const Duration(minutes: 35)),
        ),
        isTrue,
      );

      // User interacts -> resets idle timer
      coordinator.recordUserInteraction(
        now: baseTime.add(const Duration(minutes: 36)),
      );
      expect(
        coordinator.shouldTriggerCheckIn(
          now: baseTime.add(const Duration(minutes: 40)),
        ),
        isFalse,
      );
    });

    test('generates polite check-in prompt', () {
      final coordinator = ChatProactiveEngagementCoordinator();
      final prompt = coordinator.generateCheckInPrompt(
        userName: 'Darling',
        companionName: 'Zero Two',
      );
      expect(prompt, contains('Darling'));
      expect(prompt, contains('How has your day been going?'));
    });

    test('timer lifecycle start, toggle, and stop', () {
      final coordinator = ChatProactiveEngagementCoordinator();
      expect(coordinator.isTimerRunning, isFalse);

      coordinator.startTimer(
        onCheckInTriggered: () async {},
        tickFrequency: const Duration(seconds: 1),
      );
      expect(coordinator.isTimerRunning, isTrue);

      coordinator.stopTimer();
      expect(coordinator.isTimerRunning, isFalse);

      final enabled = coordinator.toggleEnabled();
      expect(enabled, isFalse);
      expect(coordinator.isEnabled, isFalse);
    });
  });

  group('ChatLifecycleOrchestrator', () {
    late ChatVoiceWakeCoordinator voiceWake;
    late ChatAssistantModeCoordinator assistantMode;
    late ChatProactiveEngagementCoordinator proactive;
    late ChatLifecycleOrchestrator orchestrator;

    setUp(() {
      voiceWake = ChatVoiceWakeCoordinator(initialEnabled: true);
      assistantMode = ChatAssistantModeCoordinator(initialEnabled: true);
      proactive = ChatProactiveEngagementCoordinator(initialEnabled: true);
      orchestrator = ChatLifecycleOrchestrator();
    });

    test('handles backgrounding and resuming lifecycle transitions cleanly', () async {
      bool resumedCalled = false;
      bool backgroundedCalled = false;

      // App transitions to paused (backgrounded)
      await orchestrator.handleLifecycleTransition(
        AppLifecycleState.paused,
        voiceWake: voiceWake,
        assistantMode: assistantMode,
        proactive: proactive,
        onAppBackgrounded: () async => backgroundedCalled = true,
      );

      expect(orchestrator.isInForeground, isFalse);
      expect(orchestrator.lastLifecycleState, AppLifecycleState.paused);
      expect(backgroundedCalled, isTrue);

      // App transitions back to resumed (foreground)
      await orchestrator.handleLifecycleTransition(
        AppLifecycleState.resumed,
        voiceWake: voiceWake,
        assistantMode: assistantMode,
        proactive: proactive,
        onAppResumed: () async => resumedCalled = true,
      );

      expect(orchestrator.isInForeground, isTrue);
      expect(orchestrator.lastLifecycleState, AppLifecycleState.resumed);
      expect(resumedCalled, isTrue);

      // App transitions to detached
      await orchestrator.handleLifecycleTransition(
        AppLifecycleState.detached,
        voiceWake: voiceWake,
        assistantMode: assistantMode,
        proactive: proactive,
      );

      expect(orchestrator.isInForeground, isFalse);
      expect(orchestrator.lastLifecycleState, AppLifecycleState.detached);
    });
  });
}
