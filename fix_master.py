import re
with open("lib/services/utilities_core/master_state_object.dart", "r") as f:
    content = f.read()

content = content.replace("_lifeSvc = lifeSvc ?? _lifeSvc", "_lifeSvc = lifeSvc ?? SimulatedLifeLoop.instance")
content = content.replace("_attn = attn ?? _attn", "_attn = attn ?? AttentionFocusSystem.instance")
content = content.replace("_presence = presence ?? _presence", "_presence = presence ?? RealWorldPresenceEngine.instance")
content = content.replace("_world = world ?? _world", "_world = world ?? PersonalWorldBuilder.instance")
content = content.replace("_habit = habit ?? _habit", "_habit = habit ?? HabitLifeService.instance")
content = content.replace("_threads = threads ?? _threads", "_threads = threads ?? ConversationThreadMemory.instance")
content = content.replace("_selfReflection = selfReflection ?? _selfReflection", "_selfReflection = selfReflection ?? SelfReflectionService.instance")
content = content.replace("_presenceSvc = presenceSvc ?? _presenceSvc", "_presenceSvc = presenceSvc ?? ConversationPresenceService.instance")
content = content.replace("_initiatedTopics = initiatedTopics ?? _initiatedTopics", "_initiatedTopics = initiatedTopics ?? SelfInitiatedTopicsService.instance")

# Also missed `attentionStrategy = attentionStrategy ?? AttentionStrategy()`
content = content.replace(
    "_initiatedTopics = initiatedTopics ?? SelfInitiatedTopicsService.instance;",
    "_initiatedTopics = initiatedTopics ?? SelfInitiatedTopicsService.instance,\n        _attentionStrategy = attentionStrategy ?? AttentionStrategy();"
)
content = content.replace("  MasterStateObject._();\n", "")

# And check for static
content = content.replace("static final MasterStateObject instance = MasterStateObject._();", "")

with open("lib/services/utilities_core/master_state_object.dart", "w") as f:
    f.write(content)
