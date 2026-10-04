#!/bin/bash
cat << 'PYTHON' > patch.py
import re
with open("lib/services/utilities_core/master_state_object.dart", "r") as f:
    content = f.read()

# Replace instance with constructor injection
replacement = """class MasterStateObject {
  final PersonalityEngine _pe;
  final AffectionService _affSvc;
  final SimulatedLifeLoop _lifeSvc;
  final AttentionFocusSystem _attn;
  final RealWorldPresenceEngine _presence;
  final PersonalWorldBuilder _world;
  final HabitLifeService _habit;
  final EmotionalMomentEngine _emotion;
  final ConversationThreadMemory _threads;
  final SelfReflectionService _selfReflection;
  final ConversationPresenceService _presenceSvc;
  final SelfInitiatedTopicsService _initiatedTopics;

  MasterStateObject({
    PersonalityEngine? pe,
    AffectionService? affSvc,
    SimulatedLifeLoop? lifeSvc,
    AttentionFocusSystem? attn,
    RealWorldPresenceEngine? presence,
    PersonalWorldBuilder? world,
    HabitLifeService? habit,
    EmotionalMomentEngine? emotion,
    ConversationThreadMemory? threads,
    SelfReflectionService? selfReflection,
    ConversationPresenceService? presenceSvc,
    SelfInitiatedTopicsService? initiatedTopics,
  })  : _pe = pe ?? PersonalityEngine.instance,
        _affSvc = affSvc ?? AffectionService.instance,
        _lifeSvc = lifeSvc ?? SimulatedLifeLoop.instance,
        _attn = attn ?? AttentionFocusSystem.instance,
        _presence = presence ?? RealWorldPresenceEngine.instance,
        _world = world ?? PersonalWorldBuilder.instance,
        _habit = habit ?? HabitLifeService.instance,
        _emotion = emotion ?? EmotionalMomentEngine.instance,
        _threads = threads ?? ConversationThreadMemory.instance,
        _selfReflection = selfReflection ?? SelfReflectionService.instance,
        _presenceSvc = presenceSvc ?? ConversationPresenceService.instance,
        _initiatedTopics = initiatedTopics ?? SelfInitiatedTopicsService.instance;"""

content = re.sub(r'class MasterStateObject \{.*?MasterStateObject\._\(\);', replacement, content, flags=re.DOTALL)

# In _buildSnapshot, replace .instance with fields
content = content.replace("final pe = PersonalityEngine.instance;", "final pe = _pe;")
content = content.replace("final affSvc = AffectionService.instance;", "final affSvc = _affSvc;")
content = content.replace("final lifeSvc = SimulatedLifeLoop.instance;", "final lifeSvc = _lifeSvc;")
content = content.replace("final attn = AttentionFocusSystem.instance;", "final attn = _attn;")
content = content.replace("final presence = RealWorldPresenceEngine.instance;", "final presence = _presence;")
content = content.replace("final world = PersonalWorldBuilder.instance;", "final world = _world;")
content = content.replace("final habit = HabitLifeService.instance;", "final habit = _habit;")
content = content.replace("final emotion = EmotionalMomentEngine.instance;", "final emotion = _emotion;")
content = content.replace("ConversationThreadMemory.instance", "_threads")

# In buildMasterContextBlock
content = content.replace("SimulatedLifeLoop.instance", "_lifeSvc")
content = content.replace("AttentionFocusSystem.instance", "_attn")
content = content.replace("PersonalWorldBuilder.instance", "_world")
content = content.replace("RealWorldPresenceEngine.instance", "_presence")
content = content.replace("HabitLifeService.instance", "_habit")
content = content.replace("SelfReflectionService.instance", "_selfReflection")

# In checkForAutonomousMessage
content = content.replace("ConversationPresenceService.instance", "_presenceSvc")
content = content.replace("SelfInitiatedTopicsService.instance", "_initiatedTopics")

with open("lib/services/utilities_core/master_state_object.dart", "w") as f:
    f.write(content)
PYTHON
python3 patch.py
