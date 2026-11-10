import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';
import 'package:anime_waifu/models/chat_message.dart';
import 'package:anime_waifu/screens/chat/chat_controller.dart';
import 'package:anime_waifu/utils/app_logger.dart';

/// ChatControllerDelegate — Host/UI contract and delegate abstractions
/// extracted as part of the God Object split (Epic C10 / ALL_ISSUES.md:307 / #5).
///
/// In `_ChatHomePageState`, business logic, prompt formulation, API dispatch,
/// TTS/STT handling, UI scrolling, snackbar presentation, haptics, and particle
/// FX are all coupled to a single monolithic widget state class.
///
/// [ChatControllerDelegate] establishes a clean Inversion of Control (IoC) boundary
/// between the chat orchestrator / controller and the host UI:
///
/// 1. Pure controllers and coordinators interact solely through this abstract contract.
/// 2. Side effects (scrolling, snackbars, haptics, particle effects, focus, audio)
///    are delegated back to the host UI.
/// 3. Facilitates 100% headless unit testing via [NoOpChatControllerDelegate] or
///    [TestChatControllerDelegate] without needing to pump widgets or mock [BuildContext].
/// 4. Provides a concrete [CallbackChatControllerDelegate] and [ChatControllerDelegateMixin]
///    for incremental adoption by `_ChatHomePageState` and future decomposed sub-controllers.
abstract class ChatControllerDelegate {
  // ── Feedback & Notifications ─────────────────────────────────────────────
  /// Displays a snackbar notification to the user.
  void showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  });

  /// Displays an error notice to the user and logs details for diagnostics.
  void showError(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  });

  /// Displays a lightweight transient toast or hud notice.
  void showToast(String message);

  // ── Scroll & Viewport Management ─────────────────────────────────────────
  /// Scrolls the chat message list to the most recent message at the bottom.
  void scrollToBottom({bool animate = true});

  /// Scrolls the chat list to bring a specific message index into view.
  void scrollToIndex(int index, {bool animate = true});

  // ── Composer & Text Editing ──────────────────────────────────────────────
  /// Returns the current text contents of the composer input field.
  String getComposerText();

  /// Sets or replaces the text contents of the composer input field.
  void setComposerText(String text);

  /// Clears the composer input field.
  void clearComposer();

  /// Focuses the text input field to show the soft keyboard.
  void focusComposer();

  /// Unfocuses the composer to dismiss the soft keyboard.
  void unfocusComposer();

  // ── Attachment / Media Selection ─────────────────────────────────────────
  /// Returns the path of any currently selected image attachment, or `null`.
  String? getSelectedImagePath();

  /// Sets the selected image attachment path.
  void setSelectedImagePath(String? path);

  /// Clears any currently selected image attachment.
  void clearSelectedImage();

  // ── Liveliness & Visual FX ───────────────────────────────────────────────
  /// Triggers a particle overlay burst for the specified emotion key
  /// (e.g. `'love'`, `'amused'`, `'sad'`, `'angry'`, `'excited'`).
  void triggerParticles(String emotion);

  /// Updates the displayed mood label in the companion status bar.
  void updateMood(String mood);

  /// Triggers a subtle tactile haptic vibration honoring user preferences.
  void triggerHapticFeedback();

  // ── Lifecycle & Busy State ───────────────────────────────────────────────
  /// Indicates whether the host UI is currently mounted in the widget tree.
  bool get isMounted;

  /// Updates the controller/host busy state (e.g. waiting for network response).
  void setBusy(bool isBusy);

  /// Updates the text submission lock flag (prevents concurrent sends).
  void setSubmitting(bool isSubmitting);

  /// Requests the host view to schedule a rebuild.
  void requestRebuild();

  // ── Audio & Voice Interaction ────────────────────────────────────────────
  /// Requests cancellation or stopping of any active TTS audio playback.
  Future<void> stopAudioPlayback();

  /// Requests cancellation of active speech recognition / microphone capture.
  Future<void> cancelVoiceInput();

  /// Updates the partial voice transcript preview text in the composer / bubble.
  void updateVoiceTranscript(String text);

  // ── Navigation & Sheets ──────────────────────────────────────────────────
  /// Requests the host view to open the side drawer.
  void openDrawer();

  /// Requests the host view to close the side drawer.
  void closeDrawer();

  /// Navigates to a named app route or sub-screen.
  Future<T?> navigateTo<T>(String routeName, {Object? arguments});

  // ── Message Dispatch & Optimistic Lifecycle ──────────────────────────────
  /// Called when a message has been successfully appended to the active conversation.
  void onMessageAppended(ChatMessage message);

  /// Called when an optimistic message has been dispatched under a temporary pending ID.
  void onOptimisticSendStarted(String pendingId);

  /// Called when an optimistic message is confirmed by the backend / engine.
  void onOptimisticSendConfirmed(String pendingId, String confirmedId);

  /// Called when an optimistic message failed to send and requires retry affordance.
  void onOptimisticSendFailed(String pendingId, String errorText);
}

/// A no-op implementation of [ChatControllerDelegate] where all methods are safe
/// stubs that do nothing, and queries return empty/safe defaults.
///
/// Ideal for headless execution, automated tests, or default initialization.
class NoOpChatControllerDelegate implements ChatControllerDelegate {
  const NoOpChatControllerDelegate();

  @override
  void showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  }) {}

  @override
  void showError(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {}

  @override
  void showToast(String message) {}

  @override
  void scrollToBottom({bool animate = true}) {}

  @override
  void scrollToIndex(int index, {bool animate = true}) {}

  @override
  String getComposerText() => '';

  @override
  void setComposerText(String text) {}

  @override
  void clearComposer() {}

  @override
  void focusComposer() {}

  @override
  void unfocusComposer() {}

  @override
  String? getSelectedImagePath() => null;

  @override
  void setSelectedImagePath(String? path) {}

  @override
  void clearSelectedImage() {}

  @override
  void triggerParticles(String emotion) {}

  @override
  void updateMood(String mood) {}

  @override
  void triggerHapticFeedback() {}

  @override
  bool get isMounted => true;

  @override
  void setBusy(bool isBusy) {}

  @override
  void setSubmitting(bool isSubmitting) {}

  @override
  void requestRebuild() {}

  @override
  Future<void> stopAudioPlayback() => Future.value();

  @override
  Future<void> cancelVoiceInput() => Future.value();

  @override
  void updateVoiceTranscript(String text) {}

  @override
  void openDrawer() {}

  @override
  void closeDrawer() {}

  @override
  Future<T?> navigateTo<T>(String routeName, {Object? arguments}) =>
      Future<T?>.value(null);

  @override
  void onMessageAppended(ChatMessage message) {}

  @override
  void onOptimisticSendStarted(String pendingId) {}

  @override
  void onOptimisticSendConfirmed(String pendingId, String confirmedId) {}

  @override
  void onOptimisticSendFailed(String pendingId, String errorText) {}
}

/// A test-oriented implementation of [ChatControllerDelegate] that records
/// every interaction for assertion verification in unit tests.
class TestChatControllerDelegate extends NoOpChatControllerDelegate {
  final List<String> snackbars = [];
  final List<String> errors = [];
  final List<String> toasts = [];
  int scrollToBottomCalls = 0;
  final List<int> scrolledIndices = [];
  String composerText = '';
  int focusCalls = 0;
  int unfocusCalls = 0;
  String? selectedImagePath;
  final List<String> triggeredEmotions = [];
  String? currentMood;
  int hapticCalls = 0;
  bool isBusy = false;
  bool isSubmitting = false;
  int rebuildRequests = 0;
  int stopAudioCalls = 0;
  int cancelVoiceCalls = 0;
  String voiceTranscript = '';
  int openDrawerCalls = 0;
  int closeDrawerCalls = 0;
  final List<String> navigatedRoutes = [];
  final List<ChatMessage> appendedMessages = [];
  final List<String> startedPendingIds = [];
  final Map<String, String> confirmedPendingIds = {};
  final Map<String, String> failedPendingIds = {};

  bool mockMounted = true;
  @override
  bool get isMounted => mockMounted;

  @override
  void showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  }) {
    snackbars.add(message);
  }

  @override
  void showError(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    errors.add(message);
  }

  @override
  void showToast(String message) {
    toasts.add(message);
  }

  @override
  void scrollToBottom({bool animate = true}) {
    scrollToBottomCalls++;
  }

  @override
  void scrollToIndex(int index, {bool animate = true}) {
    scrolledIndices.add(index);
  }

  @override
  String getComposerText() => composerText;

  @override
  void setComposerText(String text) {
    composerText = text;
  }

  @override
  void clearComposer() {
    composerText = '';
  }

  @override
  void focusComposer() {
    focusCalls++;
  }

  @override
  void unfocusComposer() {
    unfocusCalls++;
  }

  @override
  String? getSelectedImagePath() => selectedImagePath;

  @override
  void setSelectedImagePath(String? path) {
    selectedImagePath = path;
  }

  @override
  void clearSelectedImage() {
    selectedImagePath = null;
  }

  @override
  void triggerParticles(String emotion) {
    triggeredEmotions.add(emotion);
  }

  @override
  void updateMood(String mood) {
    currentMood = mood;
  }

  @override
  void triggerHapticFeedback() {
    hapticCalls++;
  }

  @override
  void setBusy(bool isBusy) {
    this.isBusy = isBusy;
  }

  @override
  void setSubmitting(bool isSubmitting) {
    this.isSubmitting = isSubmitting;
  }

  @override
  void requestRebuild() {
    rebuildRequests++;
  }

  @override
  Future<void> stopAudioPlayback() {
    stopAudioCalls++;
    return Future.value();
  }

  @override
  Future<void> cancelVoiceInput() {
    cancelVoiceCalls++;
    return Future.value();
  }

  @override
  void updateVoiceTranscript(String text) {
    voiceTranscript = text;
  }

  @override
  void openDrawer() {
    openDrawerCalls++;
  }

  @override
  void closeDrawer() {
    closeDrawerCalls++;
  }

  @override
  Future<T?> navigateTo<T>(String routeName, {Object? arguments}) {
    navigatedRoutes.add(routeName);
    return Future<T?>.value(null);
  }

  @override
  void onMessageAppended(ChatMessage message) {
    appendedMessages.add(message);
  }

  @override
  void onOptimisticSendStarted(String pendingId) {
    startedPendingIds.add(pendingId);
  }

  @override
  void onOptimisticSendConfirmed(String pendingId, String confirmedId) {
    confirmedPendingIds[pendingId] = confirmedId;
  }

  @override
  void onOptimisticSendFailed(String pendingId, String errorText) {
    failedPendingIds[pendingId] = errorText;
  }

  void reset() {
    snackbars.clear();
    errors.clear();
    toasts.clear();
    scrollToBottomCalls = 0;
    scrolledIndices.clear();
    composerText = '';
    focusCalls = 0;
    unfocusCalls = 0;
    selectedImagePath = null;
    triggeredEmotions.clear();
    currentMood = null;
    hapticCalls = 0;
    isBusy = false;
    isSubmitting = false;
    rebuildRequests = 0;
    stopAudioCalls = 0;
    cancelVoiceCalls = 0;
    voiceTranscript = '';
    openDrawerCalls = 0;
    closeDrawerCalls = 0;
    navigatedRoutes.clear();
    appendedMessages.clear();
    startedPendingIds.clear();
    confirmedPendingIds.clear();
    failedPendingIds.clear();
    mockMounted = true;
  }
}

/// A callback-driven implementation of [ChatControllerDelegate] that allows
/// binding individual hooks without requiring a full subclass.
class CallbackChatControllerDelegate implements ChatControllerDelegate {
  final void Function(
    String message, {
    Duration? duration,
    SnackBarAction? action,
  })? onShowSnackBar;
  final void Function(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  })? onShowError;
  final void Function(String message)? onShowToast;
  final void Function({bool? animate})? onScrollToBottom;
  final void Function(int index, {bool? animate})? onScrollToIndex;
  final String Function()? onGetComposerText;
  final void Function(String text)? onSetComposerText;
  final VoidCallback? onClearComposer;
  final VoidCallback? onFocusComposer;
  final VoidCallback? onUnfocusComposer;
  final String? Function()? onGetSelectedImagePath;
  final void Function(String? path)? onSetSelectedImagePath;
  final VoidCallback? onClearSelectedImage;
  final void Function(String emotion)? onTriggerParticles;
  final void Function(String mood)? onUpdateMood;
  final VoidCallback? onTriggerHapticFeedback;
  final bool Function()? onIsMounted;
  final void Function(bool isBusy)? onSetBusy;
  final void Function(bool isSubmitting)? onSetSubmitting;
  final VoidCallback? onRequestRebuild;
  final Future<void> Function()? onStopAudioPlayback;
  final Future<void> Function()? onCancelVoiceInput;
  final void Function(String text)? onUpdateVoiceTranscript;
  final VoidCallback? onOpenDrawer;
  final VoidCallback? onCloseDrawer;
  final Future<dynamic> Function(String routeName, {Object? arguments})?
      onNavigateTo;
  final void Function(ChatMessage message)? onMessageAppendedCallback;
  final void Function(String pendingId)? onOptimisticSendStartedCallback;
  final void Function(String pendingId, String confirmedId)?
      onOptimisticSendConfirmedCallback;
  final void Function(String pendingId, String errorText)?
      onOptimisticSendFailedCallback;

  const CallbackChatControllerDelegate({
    this.onShowSnackBar,
    this.onShowError,
    this.onShowToast,
    this.onScrollToBottom,
    this.onScrollToIndex,
    this.onGetComposerText,
    this.onSetComposerText,
    this.onClearComposer,
    this.onFocusComposer,
    this.onUnfocusComposer,
    this.onGetSelectedImagePath,
    this.onSetSelectedImagePath,
    this.onClearSelectedImage,
    this.onTriggerParticles,
    this.onUpdateMood,
    this.onTriggerHapticFeedback,
    this.onIsMounted,
    this.onSetBusy,
    this.onSetSubmitting,
    this.onRequestRebuild,
    this.onStopAudioPlayback,
    this.onCancelVoiceInput,
    this.onUpdateVoiceTranscript,
    this.onOpenDrawer,
    this.onCloseDrawer,
    this.onNavigateTo,
    this.onMessageAppendedCallback,
    this.onOptimisticSendStartedCallback,
    this.onOptimisticSendConfirmedCallback,
    this.onOptimisticSendFailedCallback,
  });

  @override
  void showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  }) => onShowSnackBar?.call(message, duration: duration, action: action);

  @override
  void showError(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) => onShowError?.call(message, error: error, stackTrace: stackTrace);

  @override
  void showToast(String message) => onShowToast?.call(message);

  @override
  void scrollToBottom({bool animate = true}) =>
      onScrollToBottom?.call(animate: animate);

  @override
  void scrollToIndex(int index, {bool animate = true}) =>
      onScrollToIndex?.call(index, animate: animate);

  @override
  String getComposerText() => onGetComposerText?.call() ?? '';

  @override
  void setComposerText(String text) => onSetComposerText?.call(text);

  @override
  void clearComposer() => onClearComposer?.call();

  @override
  void focusComposer() => onFocusComposer?.call();

  @override
  void unfocusComposer() => onUnfocusComposer?.call();

  @override
  String? getSelectedImagePath() => onGetSelectedImagePath?.call();

  @override
  void setSelectedImagePath(String? path) => onSetSelectedImagePath?.call(path);

  @override
  void clearSelectedImage() => onClearSelectedImage?.call();

  @override
  void triggerParticles(String emotion) => onTriggerParticles?.call(emotion);

  @override
  void updateMood(String mood) => onUpdateMood?.call(mood);

  @override
  void triggerHapticFeedback() => onTriggerHapticFeedback?.call();

  @override
  bool get isMounted => onIsMounted?.call() ?? true;

  @override
  void setBusy(bool isBusy) => onSetBusy?.call(isBusy);

  @override
  void setSubmitting(bool isSubmitting) => onSetSubmitting?.call(isSubmitting);

  @override
  void requestRebuild() => onRequestRebuild?.call();

  @override
  Future<void> stopAudioPlayback() =>
      onStopAudioPlayback?.call() ?? Future.value();

  @override
  Future<void> cancelVoiceInput() =>
      onCancelVoiceInput?.call() ?? Future.value();

  @override
  void updateVoiceTranscript(String text) =>
      onUpdateVoiceTranscript?.call(text);

  @override
  void openDrawer() => onOpenDrawer?.call();

  @override
  void closeDrawer() => onCloseDrawer?.call();

  @override
  Future<T?> navigateTo<T>(String routeName, {Object? arguments}) async {
    final nav = onNavigateTo;
    if (nav != null) {
      final res = await nav(routeName, arguments: arguments);
      if (res is T) return res;
    }
    return null;
  }

  @override
  void onMessageAppended(ChatMessage message) =>
      onMessageAppendedCallback?.call(message);

  @override
  void onOptimisticSendStarted(String pendingId) =>
      onOptimisticSendStartedCallback?.call(pendingId);

  @override
  void onOptimisticSendConfirmed(String pendingId, String confirmedId) =>
      onOptimisticSendConfirmedCallback?.call(pendingId, confirmedId);

  @override
  void onOptimisticSendFailed(String pendingId, String errorText) =>
      onOptimisticSendFailedCallback?.call(pendingId, errorText);
}

/// A mixin for Flutter [State] classes that provides standard widget-tree
/// implementations of [ChatControllerDelegate].
mixin ChatControllerDelegateMixin<T extends StatefulWidget> on State<T>
    implements ChatControllerDelegate {
  @override
  bool get isMounted => mounted;

  @override
  void showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
    SnackBarAction? action,
  }) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: duration,
        action: action,
      ),
    );
  }

  @override
  void showError(
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    if (error != null) {
      AppLogger.warn(
        'ChatControllerDelegate',
        '$message: $error',
        error,
        stackTrace,
      );
    } else {
      AppLogger.warn('ChatControllerDelegate', message);
    }
    showSnackBar(message);
  }

  @override
  void showToast(String message) {
    showSnackBar(message, duration: const Duration(seconds: 1));
  }

  @override
  void triggerHapticFeedback() {
    HapticGate.run(HapticFeedback.selectionClick);
  }

  @override
  void requestRebuild() {
    if (mounted) setState(() {});
  }

  @override
  Future<void> stopAudioPlayback() => Future.value();

  @override
  Future<void> cancelVoiceInput() => Future.value();

  @override
  void openDrawer() {
    if (mounted) Scaffold.maybeOf(context)?.openDrawer();
  }

  @override
  void closeDrawer() {
    if (mounted) Scaffold.maybeOf(context)?.closeDrawer();
  }

  @override
  Future<R?> navigateTo<R>(String routeName, {Object? arguments}) {
    if (!mounted) return Future<R?>.value(null);
    return Navigator.of(context).pushNamed<R>(routeName, arguments: arguments);
  }
}

/// Coordinates chat input submissions and optimistic message handling using
/// [ChatController] pure rules and delegating UI side effects to a [ChatControllerDelegate].
///
/// Extracted from `_ChatHomePageState._sendMessage` to reduce god-object complexity (C10).
class ChatSendCoordinator {
  final ChatControllerDelegate delegate;
  DateTime? _lastSendAcceptedAt;

  ChatSendCoordinator({required this.delegate});

  DateTime? get lastSendAcceptedAt => _lastSendAcceptedAt;

  /// Resets the send cooldown clock (e.g. on session restart or clear).
  void resetSendCooldown() => _lastSendAcceptedAt = null;

  /// Evaluates whether a new message can be sent right now according to debounce rules.
  bool canSendNow({DateTime? now}) {
    final current = now ?? DateTime.now();
    return ChatController.canSendNow(
      lastSendAt: _lastSendAcceptedAt,
      now: current,
    );
  }

  /// Attempts to submit a user message through the delegate, validating length,
  /// triggering optimistic send lifecycle, and clearing inputs.
  ///
  /// Returns the created optimistic [ChatMessage] if accepted, or `null` if debounced/empty.
  ChatMessage? prepareAndAcceptSend({
    required String rawText,
    String? imagePath,
    DateTime? now,
    int maxCharacterLimit = 5000,
  }) {
    final timestamp = now ?? DateTime.now();
    if (!canSendNow(now: timestamp)) {
      final remainingMs = ChatController.remainingSendCooldownMs(
        lastSendAt: _lastSendAcceptedAt,
        now: timestamp,
      );
      AppLogger.debug(
        'ChatSendCoordinator',
        'Send debounced: remaining cooldown is ${remainingMs ?? 0}ms',
      );
      return null;
    }

    var text = rawText.trim();
    if (text.isEmpty && imagePath == null) return null;

    _lastSendAcceptedAt = timestamp;

    if (text.length > maxCharacterLimit) {
      text = text.substring(0, maxCharacterLimit);
      delegate.showSnackBar('Input truncated to $maxCharacterLimit characters.');
    }

    // Lock submission state and clear composer through delegate
    delegate.setSubmitting(true);
    delegate.setBusy(true);
    delegate.clearComposer();
    if (imagePath != null) {
      delegate.clearSelectedImage();
    }

    // Generate optimistic user message
    final pendingId =
        '${ChatController.pendingIdPrefix}${timestamp.microsecondsSinceEpoch}';
    final message = ChatMessage(
      id: pendingId,
      role: 'user',
      content: text,
      imagePath: imagePath,
      timestamp: timestamp,
    );

    delegate.onOptimisticSendStarted(pendingId);
    delegate.onMessageAppended(message);
    delegate.scrollToBottom();

    return message;
  }

  /// Checks whether [text] should trigger an immediate fast greeting,
  /// and dispatches the greeting response message if so.
  bool tryHandleFastGreeting(String text) {
    if (!ChatController.shouldUseLightweightResponse(text)) {
      return false;
    }

    final reply = ChatController.buildFastGreetingReply(text);
    final assistantMsg = ChatMessage(
      role: 'assistant',
      content: reply,
      timestamp: DateTime.now(),
    );

    delegate.onMessageAppended(assistantMsg);
    delegate.setSubmitting(false);
    delegate.setBusy(false);
    delegate.scrollToBottom();
    return true;
  }

  /// Triggers love emotion particles if [text] contains a love declaration.
  bool checkAndTriggerLoveParticles(String text) {
    if (ChatController.containsLoveDeclaration(text)) {
      delegate.triggerParticles('love');
      return true;
    }
    return false;
  }

  /// Confirms an optimistic message dispatch when the remote response resolves.
  void handleOptimisticSuccess({
    required String pendingId,
    required String confirmedId,
  }) {
    delegate.onOptimisticSendConfirmed(pendingId, confirmedId);
    delegate.setSubmitting(false);
    delegate.setBusy(false);
  }

  /// Marks an optimistic message as failed and provides user failure notification.
  ChatMessage handleOptimisticFailure({
    required String pendingId,
    required String originalText,
    String? userNotice,
  }) {
    final failureContent = ChatController.optimisticFailureContent(originalText);
    delegate.onOptimisticSendFailed(pendingId, failureContent);
    delegate.setSubmitting(false);
    delegate.setBusy(false);
    if (userNotice != null && userNotice.isNotEmpty) {
      delegate.showSnackBar(userNotice);
    }
    return ChatMessage(
      id: pendingId,
      role: 'user',
      content: failureContent,
    );
  }

  /// Recovers the original user text from a failed optimistic message.
  String? recoverFailedContent(String failedMessageContent) {
    return ChatController.recoverFailedContent(failedMessageContent);
  }
}
