import re
with open("lib/services/utilities_core/master_state_object.dart", "r") as f:
    content = f.read()

# add import
if "attention_strategy.dart" not in content:
    content = "import 'package:anime_waifu/services/ai_personalization/attention_strategy.dart';\n" + content

# add strategy field
if "final AttentionStrategy _attentionStrategy;" not in content:
    content = content.replace(
        "final SelfInitiatedTopicsService _initiatedTopics;", 
        "final SelfInitiatedTopicsService _initiatedTopics;\n  final AttentionStrategy _attentionStrategy;"
    )
    content = content.replace(
        "SelfInitiatedTopicsService? initiatedTopics,",
        "SelfInitiatedTopicsService? initiatedTopics,\n    AttentionStrategy? attentionStrategy,"
    )
    content = content.replace(
        "_initiatedTopics = initiatedTopics ?? SelfInitiatedTopicsService.instance;",
        "_initiatedTopics = initiatedTopics ?? SelfInitiatedTopicsService.instance,\n        _attentionStrategy = attentionStrategy ?? AttentionStrategy();"
    )

old_block = """    // Attention-based instruction
    if (snap.attentionLevel == AttentionLevel.low) {
      buf.writeln(
          '// CRITICAL: User attention is LOW. Keep response under 2 sentences. Be impactful.');
    } else if (snap.attentionLevel == AttentionLevel.high) {
      buf.writeln(
          '// User is fully engaged. You can go deeper, be more expressive.');
    }"""

new_block = """    // Attention-based instruction
    final instruction = _attentionStrategy.getInstruction(snap.attentionLevel);
    if (instruction.isNotEmpty) {
      buf.writeln(instruction);
    }"""

content = content.replace(old_block, new_block)

with open("lib/services/utilities_core/master_state_object.dart", "w") as f:
    f.write(content)
