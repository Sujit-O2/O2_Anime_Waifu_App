import 'package:flutter_test/flutter_test.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/screens/chat/chat_controller.dart';

void main() {
  group('NoOpChatControllerDelegate', () {
    const delegate = NoOpChatControllerDelegate();

    test('returns safe defaults and completes without throwing', () async {
      expect(delegate.isMounted, isTrue);
      expect(delegate.getComposerText(), '');
      expect(delegate.getSelectedImagePath(), isNull);

      // Verify void methods do not throw
      delegate.showSnackBar('test');
      delegate.showError('err');
      delegate.showToast('toast');
      delegate.scrollToBottom();
      delegate.scrollToIndex(0);
      delegate.setComposerText('hi');
      delegate.clearComposer();
      delegate.focusComposer();
      delegate.unfocusComposer();
      delegate.setSelectedImagePath('path');
      delegate.clearSelectedImage();
      delegate.triggerParticles('love');
      delegate.updateMood('Happy');
      delegate.triggerHapticFeedback();
      delegate.setBusy(true);
      delegate.setSubmitting(true);
      delegate.requestRebuild();
      delegate.updateVoiceTranscript('test');
      delegate.openDrawer();
      delegate.closeDrawer();
      delegate.onMessageAppended(ChatMessage(role: 'user', content: 'test'));
      delegate.onOptimisticSendStarted('pending_1');
      delegate.onOptimisticSendConfirmed('pending_1', '1');
      delegate.onOptimisticSendFailed('pending_1', 'error');

      // Verify async methods resolve cleanly
      await expectLater(delegate.stopAudioPlayback(), completes);
      await expectLater(delegate.cancelVoiceInput(), completes);
      expect(await delegate.navigateTo<String>('/route'), isNull);
    });
  });

  group('TestChatControllerDelegate', () {
    late TestChatControllerDelegate delegate;

    setUp(() {
      delegate = TestChatControllerDelegate();
    });

    test('records invocations and state changes accurately', () async {
      delegate.showSnackBar('Hello snackbar');
      expect(delegate.snackbars, ['Hello snackbar']);

      delegate.showError('Something broke');
      expect(delegate.errors, ['Something broke']);

      delegate.showToast('Toast message');
      expect(delegate.toasts, ['Toast message']);

      delegate.scrollToBottom();
      expect(delegate.scrollToBottomCalls, 1);

      delegate.scrollToIndex(5);
      expect(delegate.scrolledIndices, [5]);

      delegate.setComposerText('Typed text');
      expect(delegate.getComposerText(), 'Typed text');
      expect(delegate.composerText, 'Typed text');

      delegate.clearComposer();
      expect(delegate.getComposerText(), '');

      delegate.focusComposer();
      expect(delegate.focusCalls, 1);

      delegate.unfocusComposer();
      expect(delegate.unfocusCalls, 1);

      delegate.setSelectedImagePath('/path/to/img.png');
      expect(delegate.getSelectedImagePath(), '/path/to/img.png');

      delegate.clearSelectedImage();
      expect(delegate.getSelectedImagePath(), isNull);

      delegate.triggerParticles('love');
      expect(delegate.triggeredEmotions, ['love']);

      delegate.updateMood('Excited');
      expect(delegate.currentMood, 'Excited');

      delegate.triggerHapticFeedback();
      expect(delegate.hapticCalls, 1);

      delegate.setBusy(true);
      expect(delegate.isBusy, isTrue);

      delegate.setSubmitting(true);
      expect(delegate.isSubmitting, isTrue);

      delegate.requestRebuild();
      expect(delegate.rebuildRequests, 1);

      await delegate.stopAudioPlayback();
      expect(delegate.stopAudioCalls, 1);

      await delegate.cancelVoiceInput();
      expect(delegate.cancelVoiceCalls, 1);

      delegate.updateVoiceTranscript('voice stream');
      expect(delegate.voiceTranscript, 'voice stream');

      delegate.openDrawer();
      expect(delegate.openDrawerCalls, 1);

      delegate.closeDrawer();
      expect(delegate.closeDrawerCalls, 1);

      await delegate.navigateTo('/settings');
      expect(delegate.navigatedRoutes, ['/settings']);

      final testMsg = ChatMessage(id: 'msg_1', role: 'user', content: 'test');
      delegate.onMessageAppended(testMsg);
      expect(delegate.appendedMessages, [testMsg]);

      delegate.onOptimisticSendStarted('pending_123');
      expect(delegate.startedPendingIds, ['pending_123']);

      delegate.onOptimisticSendConfirmed('pending_123', 'real_123');
      expect(delegate.confirmedPendingIds['pending_123'], 'real_123');

      delegate.onOptimisticSendFailed('pending_123', 'Network error');
      expect(delegate.failedPendingIds['pending_123'], 'Network error');

      // Test reset clears everything
      delegate.reset();
      expect(delegate.snackbars, isEmpty);
      expect(delegate.errors, isEmpty);
      expect(delegate.toasts, isEmpty);
      expect(delegate.scrollToBottomCalls, 0);
      expect(delegate.scrolledIndices, isEmpty);
      expect(delegate.composerText, '');
      expect(delegate.focusCalls, 0);
      expect(delegate.unfocusCalls, 0);
      expect(delegate.selectedImagePath, isNull);
      expect(delegate.triggeredEmotions, isEmpty);
      expect(delegate.currentMood, isNull);
      expect(delegate.hapticCalls, 0);
      expect(delegate.isBusy, isFalse);
      expect(delegate.isSubmitting, isFalse);
      expect(delegate.rebuildRequests, 0);
      expect(delegate.stopAudioCalls, 0);
      expect(delegate.cancelVoiceCalls, 0);
      expect(delegate.voiceTranscript, '');
      expect(delegate.openDrawerCalls, 0);
      expect(delegate.closeDrawerCalls, 0);
      expect(delegate.navigatedRoutes, isEmpty);
      expect(delegate.appendedMessages, isEmpty);
      expect(delegate.startedPendingIds, isEmpty);
      expect(delegate.confirmedPendingIds, isEmpty);
      expect(delegate.failedPendingIds, isEmpty);
    });
  });

  group('CallbackChatControllerDelegate', () {
    test('routes calls to registered callbacks', () async {
      String? snackbarMsg;
      bool scrolled = false;
      String currentText = 'initial';

      final delegate = CallbackChatControllerDelegate(
        onShowSnackBar: (msg, {duration, action}) => snackbarMsg = msg,
        onScrollToBottom: ({animate}) => scrolled = true,
        onGetComposerText: () => currentText,
        onSetComposerText: (t) => currentText = t,
      );

      delegate.showSnackBar('Notice');
      expect(snackbarMsg, 'Notice');

      delegate.scrollToBottom();
      expect(scrolled, isTrue);

      expect(delegate.getComposerText(), 'initial');
      delegate.setComposerText('updated');
      expect(delegate.getComposerText(), 'updated');

      // Unset callbacks should not throw
      delegate.triggerParticles('amused');
      delegate.triggerHapticFeedback();
      expect(delegate.isMounted, isTrue);
      await expectLater(delegate.stopAudioPlayback(), completes);
    });
  });

  group('ChatSendCoordinator (C10 god object decoupling)', () {
    late TestChatControllerDelegate delegate;
    late ChatSendCoordinator coordinator;
    final t0 = DateTime(2026, 1, 1, 12, 0, 0);

    setUp(() {
      delegate = TestChatControllerDelegate();
      coordinator = ChatSendCoordinator(delegate: delegate);
    });

    test('prepareAndAcceptSend accepts valid message and initializes optimistic state', () {
      final msg = coordinator.prepareAndAcceptSend(
        rawText: 'Hello companion!',
        now: t0,
      );

      expect(msg, isNotNull);
      expect(msg!.role, 'user');
      expect(msg.content, 'Hello companion!');
      expect(msg.id, startsWith(ChatController.pendingIdPrefix));

      expect(delegate.isSubmitting, isTrue);
      expect(delegate.isBusy, isTrue);
      expect(delegate.composerText, '');
      expect(delegate.startedPendingIds, [msg.id]);
      expect(delegate.appendedMessages, [msg]);
      expect(delegate.scrollToBottomCalls, 1);
      expect(coordinator.lastSendAcceptedAt, t0);
    });

    test('prepareAndAcceptSend rejects send during debounce cooldown', () {
      coordinator.prepareAndAcceptSend(rawText: 'First', now: t0);

      // Rapid follow-up within 40ms should be debounced
      final duplicate = coordinator.prepareAndAcceptSend(
        rawText: 'Second',
        now: t0.add(const Duration(milliseconds: 40)),
      );

      expect(duplicate, isNull);
      expect(delegate.appendedMessages.length, 1);
    });

    test('prepareAndAcceptSend allows send after debounce window expires', () {
      coordinator.prepareAndAcceptSend(rawText: 'First', now: t0);

      final next = coordinator.prepareAndAcceptSend(
        rawText: 'Second',
        now: t0.add(ChatController.minimumSendInterval),
      );

      expect(next, isNotNull);
      expect(delegate.appendedMessages.length, 2);
    });

    test('prepareAndAcceptSend ignores empty text without an image', () {
      final empty = coordinator.prepareAndAcceptSend(rawText: '   ', now: t0);
      expect(empty, isNull);
      expect(delegate.appendedMessages, isEmpty);
    });

    test('prepareAndAcceptSend truncates oversized input and notifies via delegate', () {
      final oversized = 'a' * 5500;
      final msg = coordinator.prepareAndAcceptSend(
        rawText: oversized,
        now: t0,
        maxCharacterLimit: 5000,
      );

      expect(msg, isNotNull);
      expect(msg!.content.length, 5000);
      expect(delegate.snackbars, contains('Input truncated to 5000 characters.'));
    });

    test('tryHandleFastGreeting handles simple greetings and releases locks', () {
      final handled = coordinator.tryHandleFastGreeting('hey');
      expect(handled, isTrue);

      expect(delegate.appendedMessages.length, 1);
      final reply = delegate.appendedMessages.first;
      expect(reply.role, 'assistant');
      expect(reply.content, contains('darling'));
      expect(delegate.isSubmitting, isFalse);
      expect(delegate.isBusy, isFalse);
      expect(delegate.scrollToBottomCalls, 1);
    });

    test('tryHandleFastGreeting ignores non-greeting messages', () {
      final handled = coordinator.tryHandleFastGreeting('What is quantum computing?');
      expect(handled, isFalse);
      expect(delegate.appendedMessages, isEmpty);
    });

    test('checkAndTriggerLoveParticles triggers love particles on declaration', () {
      expect(coordinator.checkAndTriggerLoveParticles('I love you so much'), isTrue);
      expect(delegate.triggeredEmotions, ['love']);

      expect(coordinator.checkAndTriggerLoveParticles('pass the salt'), isFalse);
    });

    test('handleOptimisticSuccess confirms pending message and clears busy states', () {
      delegate.setSubmitting(true);
      delegate.setBusy(true);

      coordinator.handleOptimisticSuccess(
        pendingId: 'pending_100',
        confirmedId: 'real_100',
      );

      expect(delegate.confirmedPendingIds['pending_100'], 'real_100');
      expect(delegate.isSubmitting, isFalse);
      expect(delegate.isBusy, isFalse);
    });

    test('handleOptimisticFailure marks failed message and preserves original text', () {
      delegate.setSubmitting(true);
      delegate.setBusy(true);

      final failedMsg = coordinator.handleOptimisticFailure(
        pendingId: 'pending_200',
        originalText: 'Important thought',
        userNotice: 'Failed to send message',
      );

      expect(delegate.failedPendingIds['pending_200'], contains(ChatController.optimisticFailurePrefix));
      expect(delegate.isSubmitting, isFalse);
      expect(delegate.isBusy, isFalse);
      expect(delegate.snackbars, ['Failed to send message']);

      // Recover original content
      final recovered = coordinator.recoverFailedContent(failedMsg.content);
      expect(recovered, 'Important thought');
    });

    test('resetSendCooldown clears lastSendAcceptedAt', () {
      coordinator.prepareAndAcceptSend(rawText: 'First', now: t0);
      expect(coordinator.lastSendAcceptedAt, isNotNull);

      coordinator.resetSendCooldown();
      expect(coordinator.lastSendAcceptedAt, isNull);
    });

    // ── Agent B wiring: optimistic lifecycle as driven by the chat page ─────
    test('success roundtrip: pending id promotes to confirmed id, locks release', () {
      final optimistic = coordinator.prepareAndAcceptSend(
        rawText: 'Miss you already',
        now: t0,
      );
      expect(optimistic, isNotNull);
      expect(optimistic!.id, startsWith(ChatController.pendingIdPrefix));
      expect(delegate.startedPendingIds, [optimistic.id]);
      expect(optimistic.content, 'Miss you already');

      coordinator.handleOptimisticSuccess(
        pendingId: optimistic.id,
        confirmedId: ChatController.confirmedIdFor(optimistic.id),
      );

      // pending_ prefix is stripped for the persisted id.
      expect(
        delegate.confirmedPendingIds[optimistic.id],
        optimistic.id.substring(ChatController.pendingIdPrefix.length),
      );
      expect(delegate.confirmedPendingIds.values, everyElement(isNot(startsWith(ChatController.pendingIdPrefix))));
      expect(delegate.isSubmitting, isFalse);
      expect(delegate.isBusy, isFalse);
    });

    test('failure roundtrip: failure content is built and original recovers', () {
      final optimistic = coordinator.prepareAndAcceptSend(
        rawText: 'The exact wording to retry',
        now: t0,
      );
      expect(optimistic, isNotNull);

      final failed = coordinator.handleOptimisticFailure(
        pendingId: optimistic!.id,
        originalText: optimistic.content,
      );

      // Failure content carries the retryable marker + original text.
      expect(failed.content, startsWith(ChatController.optimisticFailurePrefix));
      expect(
        coordinator.recoverFailedContent(failed.content),
        'The exact wording to retry',
      );
      // The bubble keeps the pending id, not a confirmed one, on failure.
      expect(failed.id, optimistic.id);
      expect(delegate.isSubmitting, isFalse);
      expect(delegate.isBusy, isFalse);
      expect(delegate.snackbars, isEmpty, reason: 'no user notice was requested');
    });

    test('image-only send accepts the optimistic message with the image path', () {
      final optimistic = coordinator.prepareAndAcceptSend(
        rawText: '   ',
        imagePath: '/cache/picked.png',
        now: t0,
      );
      expect(optimistic, isNotNull);
      expect(optimistic!.content, '');
      expect(optimistic.imagePath, '/cache/picked.png');
      expect(delegate.composerText, '');
    });
  });
}
