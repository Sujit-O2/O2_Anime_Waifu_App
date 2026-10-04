import 'package:anime_waifu/services/ai_personalization/attention_focus_system.dart';

class AttentionStrategy {
  String getInstruction(AttentionLevel level) {
    if (level == AttentionLevel.low) {
      return '// CRITICAL: User attention is LOW. Keep response under 2 sentences. Be impactful.';
    } else if (level == AttentionLevel.high) {
      return '// User is fully engaged. You can go deeper, be more expressive.';
    }
    return '';
  }
}
