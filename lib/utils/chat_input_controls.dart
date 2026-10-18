class ChatInputControls {
  const ChatInputControls._();

  static bool canStartManualMic({
    required bool isBusy,
    required bool isSpeaking,
    required bool isListening,
    required bool isManualMicSession,
  }) {
    return !isBusy && !isSpeaking && !isListening && !isManualMicSession;
  }

  static bool canShowProactiveInAppMessage({
    required bool proactiveEnabled,
    required bool isChatScreenVisible,
    required bool isAppForeground,
    required bool isBusy,
  }) {
    if (!proactiveEnabled) return false;
    if (!isAppForeground) return true;
    if (isBusy) return false;
    return !isChatScreenVisible;
  }

  static bool shouldUseLightweightResponse(String text) {
    final value = text.trim().toLowerCase();
    if (value.isEmpty) return false;
    if (value.length > 24) return false;

    final greetings = {
      'hi',
      'hello',
      'hey',
      'hii',
      'hiii',
      'yo',
      'hola',
      'hey there',
      'hello there',
      'hi there',
      'hey there!',
    };

    return greetings.contains(value) ||
        value.startsWith('hi ') ||
        value.startsWith('hello ') ||
        value.startsWith('hey ') ||
        value.startsWith('hii ') ||
        value.startsWith('yo ');
  }

  static bool canSend({
    required bool hasText,
    required bool isListening,
    required bool isBusy,
    bool isSubmitting = false,
  }) {
    return hasText && !isListening && !isBusy && !isSubmitting;
  }
}
