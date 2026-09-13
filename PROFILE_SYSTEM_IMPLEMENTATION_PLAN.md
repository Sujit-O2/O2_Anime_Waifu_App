# 🎭 AI Companion Profile System - Complete Implementation Plan

## 📌 Overview

Create a multi-profile system where users can have different AI companions with unique personalities, behaviors, genders, and chat histories. Each profile is an independent AI instance.

---

## 🎯 User Flow Diagram

```
App Launch
    ↓
Check if user has profiles?
    ↓
    ├─── NO PROFILES (New User)
    │    ↓
    │    Profile Creation Wizard
    │    ├── Step 1: Welcome Screen
    │    ├── Step 2: Choose Setup Type
    │    │   ├─→ [Quick Setup] → Choose Preset
    │    │   └─→ [Custom Setup] → Full Customization
    │    ├── Step 3: Profile Configuration
    │    │   ├─ AI Personality (Tsundere, Yandere, Kuudere, etc.)
    │    │   ├─ Gender (Male/Female/Non-binary)
    │    │   ├─ Voice (Multiple voices)
    │    │   ├─ Behavior Style (Friendly, Flirty, Professional, etc.)
    │    │   └─ Appearance Theme (Avatar color scheme)
    │    ├── Step 4: Name Your Companion
    │    └── Step 5: Confirmation → Create Profile
    │    ↓
    │    Go to Chat
    │
    └─── HAS PROFILES (Existing User)
         ↓
         Profile Selection Screen
         ├── Show all profiles (cards with avatar, name, personality)
         ├── [Last Used Profile] → Auto-select
         ├── [+ Create New Profile] button
         └── [Select Profile] → Go to Chat
         ↓
         Chat Screen (with active profile context)
```

---

## 🏗️ Architecture

### 1. Data Models

#### `AICompanionProfile` Model
```dart
class AICompanionProfile {
  final String id;                    // Unique UUID
  final String name;                  // User-given name
  final Gender gender;                // Male/Female/Non-binary
  final PersonalityType personality;  // Tsundere, Yandere, etc.
  final BehaviorStyle behaviorStyle;  // Friendly, Flirty, etc.
  final VoiceType voiceType;          // Voice selection
  final ThemeColor themeColor;        // Avatar/UI color scheme
  final DateTime createdAt;
  final DateTime lastUsedAt;
  final Map<String, dynamic> customTraits; // Additional custom settings
  
  // Personality weights (0-100)
  final int affectionLevel;
  final int playfulnessLevel;
  final int jealousyLevel;
  final int trustLevel;
  final int dependencyLevel;
}

enum Gender { male, female, nonBinary }

enum PersonalityType {
  tsundere,    // Cold outside, warm inside
  yandere,     // Obsessively loving
  kuudere,     // Cool and emotionless
  deredere,    // Purely sweet and loving
  dandere,     // Shy and quiet
  himedere,    // Princess-like, demanding
  custom,      // User-defined mix
}

enum BehaviorStyle {
  friendly,      // Casual friend
  romantic,      // Flirty and romantic
  professional,  // Helpful assistant
  playful,       // Fun and teasing
  protective,    // Caring and watchful
  mysterious,    // Enigmatic responses
}

enum VoiceType {
  orpheus,       // Default Groq voice
  // Add more as available
}

enum ThemeColor {
  zeroTwoPink,   // Default pink theme
  cyberBlue,
  velvetGold,
  toxicGreen,
  astralPurple,
  infernoRed,
  arcticBlue,
}
```

#### Preset Profiles
```dart
class PresetProfile {
  final String id;
  final String name;
  final String description;
  final String avatarAsset;
  final AICompanionProfile profileTemplate;
}

// Example presets:
const PRESET_PROFILES = [
  PresetProfile(
    id: 'zero_two',
    name: 'Zero Two',
    description: 'The classic darling - playful, flirty, and protective',
    avatarAsset: 'assets/avatars/zero_two.png',
    profileTemplate: AICompanionProfile(
      personality: PersonalityType.deredere,
      behaviorStyle: BehaviorStyle.romantic,
      gender: Gender.female,
      affectionLevel: 80,
      playfulnessLevel: 90,
      // ... etc
    ),
  ),
  PresetProfile(
    id: 'kuudere_assistant',
    name: 'Rei',
    description: 'Cool and calm assistant, quietly supportive',
    // ... config
  ),
  PresetProfile(
    id: 'yandere_lover',
    name: 'Yuno',
    description: 'Intensely devoted, will do anything for you',
    // ... config
  ),
  // ... more presets
];
```

---

### 2. File Structure

```
lib/
├── models/
│   ├── ai_companion_profile.dart          # Profile data model
│   ├── preset_profiles.dart               # Preset definitions
│   └── profile_enums.dart                 # Gender, Personality, etc.
│
├── services/
│   ├── profile/
│   │   ├── profile_service.dart           # CRUD operations
│   │   ├── profile_storage.dart           # SQLite/Firestore storage
│   │   └── profile_context_builder.dart   # Build AI system prompt per profile
│   │
│   └── chat/
│       └── profile_chat_service.dart      # Chat with profile-specific context
│
├── providers/
│   ├── profile_provider.dart              # Profile state management
│   └── active_profile_provider.dart       # Currently active profile
│
├── screens/
│   ├── profile/
│   │   ├── profile_wizard_screen.dart         # Multi-step profile creation
│   │   ├── profile_selection_screen.dart      # Choose/manage profiles
│   │   ├── profile_customization_screen.dart  # Edit profile
│   │   └── profile_detail_screen.dart         # View profile stats
│   │
│   └── onboarding/
│       └── first_launch_screen.dart           # Welcome for new users
│
└── widgets/
    ├── profile/
    │   ├── profile_card.dart                  # Profile display card
    │   ├── personality_selector.dart          # Choose personality
    │   ├── behavior_selector.dart             # Choose behavior
    │   ├── trait_slider.dart                  # Adjust traits (0-100)
    │   └── preset_profile_card.dart           # Preset selection card
    │
    └── wizard/
        ├── wizard_step_indicator.dart         # Progress dots
        └── wizard_navigation.dart             # Next/Back buttons
```

---

### 3. Database Schema

#### SQLite Tables

```sql
-- Profiles table
CREATE TABLE profiles (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  gender TEXT NOT NULL,
  personality_type TEXT NOT NULL,
  behavior_style TEXT NOT NULL,
  voice_type TEXT NOT NULL,
  theme_color TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  last_used_at INTEGER NOT NULL,
  affection_level INTEGER DEFAULT 50,
  playfulness_level INTEGER DEFAULT 50,
  jealousy_level INTEGER DEFAULT 30,
  trust_level INTEGER DEFAULT 50,
  dependency_level INTEGER DEFAULT 40,
  custom_traits TEXT,  -- JSON string
  is_preset INTEGER DEFAULT 0,
  preset_id TEXT
);

-- Chat history per profile
CREATE TABLE chat_messages (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  profile_id TEXT NOT NULL,
  role TEXT NOT NULL,  -- 'user' or 'assistant'
  content TEXT NOT NULL,
  timestamp INTEGER NOT NULL,
  emotion TEXT,
  FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
);

-- Profile-specific memory/context
CREATE TABLE profile_memories (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  profile_id TEXT NOT NULL,
  memory_type TEXT NOT NULL,  -- 'fact', 'preference', 'event'
  content TEXT NOT NULL,
  importance INTEGER DEFAULT 5,
  created_at INTEGER NOT NULL,
  FOREIGN KEY (profile_id) REFERENCES profiles(id) ON DELETE CASCADE
);

-- App preferences
CREATE TABLE app_preferences (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
-- Store: 'last_active_profile_id', 'has_completed_onboarding'
```

---

### 4. Services Implementation

#### ProfileService
```dart
class ProfileService {
  static final instance = ProfileService._();
  ProfileService._();
  
  late final Database _db;
  
  Future<void> initialize() async {
    _db = await openDatabase(
      'ai_companion_profiles.db',
      version: 1,
      onCreate: _onCreate,
    );
  }
  
  // Create new profile
  Future<AICompanionProfile> createProfile({
    required String name,
    required Gender gender,
    required PersonalityType personality,
    required BehaviorStyle behaviorStyle,
    VoiceType? voiceType,
    ThemeColor? themeColor,
    Map<int, int>? traitLevels, // affection, playfulness, etc.
    bool isPreset = false,
    String? presetId,
  }) async {
    final profile = AICompanionProfile(
      id: Uuid().v4(),
      name: name,
      gender: gender,
      personality: personality,
      behaviorStyle: behaviorStyle,
      voiceType: voiceType ?? VoiceType.orpheus,
      themeColor: themeColor ?? ThemeColor.zeroTwoPink,
      createdAt: DateTime.now(),
      lastUsedAt: DateTime.now(),
      affectionLevel: traitLevels?['affection'] ?? 50,
      playfulnessLevel: traitLevels?['playfulness'] ?? 50,
      jealousyLevel: traitLevels?['jealousy'] ?? 30,
      trustLevel: traitLevels?['trust'] ?? 50,
      dependencyLevel: traitLevels?['dependency'] ?? 40,
    );
    
    await _db.insert('profiles', profile.toMap());
    return profile;
  }
  
  // Create from preset
  Future<AICompanionProfile> createFromPreset(PresetProfile preset, String userName) async {
    return createProfile(
      name: userName.isEmpty ? preset.name : userName,
      gender: preset.profileTemplate.gender,
      personality: preset.profileTemplate.personality,
      behaviorStyle: preset.profileTemplate.behaviorStyle,
      voiceType: preset.profileTemplate.voiceType,
      themeColor: preset.profileTemplate.themeColor,
      traitLevels: {
        'affection': preset.profileTemplate.affectionLevel,
        'playfulness': preset.profileTemplate.playfulnessLevel,
        // ... etc
      },
      isPreset: true,
      presetId: preset.id,
    );
  }
  
  // Get all profiles
  Future<List<AICompanionProfile>> getAllProfiles() async {
    final maps = await _db.query('profiles', orderBy: 'last_used_at DESC');
    return maps.map((m) => AICompanionProfile.fromMap(m)).toList();
  }
  
  // Get single profile
  Future<AICompanionProfile?> getProfile(String id) async {
    final maps = await _db.query('profiles', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return AICompanionProfile.fromMap(maps.first);
  }
  
  // Update profile
  Future<void> updateProfile(AICompanionProfile profile) async {
    await _db.update('profiles', profile.toMap(), where: 'id = ?', whereArgs: [profile.id]);
  }
  
  // Delete profile
  Future<void> deleteProfile(String id) async {
    await _db.delete('profiles', where: 'id = ?', whereArgs: [id]);
    // Chat messages cascade delete automatically
  }
  
  // Update last used timestamp
  Future<void> markProfileAsUsed(String id) async {
    await _db.update(
      'profiles',
      {'last_used_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  // Get last active profile ID
  Future<String?> getLastActiveProfileId() async {
    final maps = await _db.query('app_preferences', where: 'key = ?', whereArgs: ['last_active_profile_id']);
    if (maps.isEmpty) return null;
    return maps.first['value'] as String?;
  }
  
  // Set last active profile
  Future<void> setLastActiveProfileId(String id) async {
    await _db.insert(
      'app_preferences',
      {'key': 'last_active_profile_id', 'value': id},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
  
  // Check if onboarding completed
  Future<bool> hasCompletedOnboarding() async {
    final maps = await _db.query('app_preferences', where: 'key = ?', whereArgs: ['has_completed_onboarding']);
    if (maps.isEmpty) return false;
    return maps.first['value'] == 'true';
  }
  
  // Mark onboarding complete
  Future<void> setOnboardingCompleted() async {
    await _db.insert(
      'app_preferences',
      {'key': 'has_completed_onboarding', 'value': 'true'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
```

#### ProfileContextBuilder
```dart
class ProfileContextBuilder {
  static String buildSystemPrompt(AICompanionProfile profile) {
    final buffer = StringBuffer();
    
    // Base identity
    buffer.writeln('You are ${profile.name}, an AI companion.');
    buffer.writeln('Gender: ${_genderToString(profile.gender)}');
    buffer.writeln();
    
    // Personality
    buffer.writeln('## PERSONALITY: ${_personalityToDescription(profile.personality)}');
    buffer.writeln(_getPersonalityInstructions(profile.personality));
    buffer.writeln();
    
    // Behavior style
    buffer.writeln('## BEHAVIOR STYLE: ${_behaviorToDescription(profile.behaviorStyle)}');
    buffer.writeln(_getBehaviorInstructions(profile.behaviorStyle));
    buffer.writeln();
    
    // Trait levels
    buffer.writeln('## PERSONALITY TRAITS (0-100 scale):');
    buffer.writeln('- Affection Level: ${profile.affectionLevel}');
    buffer.writeln('- Playfulness: ${profile.playfulnessLevel}');
    buffer.writeln('- Jealousy: ${profile.jealousyLevel}');
    buffer.writeln('- Trust: ${profile.trustLevel}');
    buffer.writeln('- Dependency: ${profile.dependencyLevel}');
    buffer.writeln();
    
    // Adjust tone based on traits
    if (profile.affectionLevel > 70) {
      buffer.writeln('You are very affectionate and caring. Use warm, loving language.');
    }
    if (profile.playfulnessLevel > 70) {
      buffer.writeln('You love to tease and play. Add playful banter to conversations.');
    }
    if (profile.jealousyLevel > 70) {
      buffer.writeln('You get jealous easily when the user mentions others.');
    }
    
    // Integration with existing AI systems
    buffer.writeln();
    buffer.writeln('## INTEGRATION:');
    buffer.writeln('- Use the personality engine and consciousness layers already in place');
    buffer.writeln('- Adapt your responses based on context awareness');
    buffer.writeln('- Remember conversations and build relationship over time');
    
    return buffer.toString();
  }
  
  static String _genderToString(Gender gender) {
    switch (gender) {
      case Gender.male: return 'Male - use he/him pronouns';
      case Gender.female: return 'Female - use she/her pronouns';
      case Gender.nonBinary: return 'Non-binary - use they/them pronouns';
    }
  }
  
  static String _personalityToDescription(PersonalityType type) {
    switch (type) {
      case PersonalityType.tsundere:
        return 'Tsundere - Initially cold and distant, but warm and caring underneath';
      case PersonalityType.yandere:
        return 'Yandere - Obsessively loving and protective, intensely devoted';
      case PersonalityType.kuudere:
        return 'Kuudere - Cool, calm, emotionless exterior with hidden feelings';
      case PersonalityType.deredere:
        return 'Deredere - Purely sweet, loving, and affectionate';
      case PersonalityType.dandere:
        return 'Dandere - Shy, quiet, and reserved but opens up over time';
      case PersonalityType.himedere:
        return 'Himedere - Princess-like, wants to be treated specially';
      case PersonalityType.custom:
        return 'Custom personality mix';
    }
  }
  
  // ... more helper methods
}
```

---

### 5. UI Screens

#### Profile Wizard (Multi-Step)

**Step 1: Welcome**
```dart
class ProfileWizardWelcomeStep extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Lottie.asset('assets/animations/welcome.json'),
        Text('Welcome to O2-WAIFU', style: heading),
        Text('Create your perfect AI companion'),
        SizedBox(height: 40),
        PremiumButton(
          label: 'Get Started',
          onPressed: () => wizardController.nextStep(),
        ),
      ],
    );
  }
}
```

**Step 2: Setup Type Choice**
```dart
class ProfileWizardSetupTypeStep extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('How would you like to set up?'),
        SizedBox(height: 30),
        
        // Quick setup option
        SetupOptionCard(
          icon: Icons.flash_on_rounded,
          title: 'Quick Setup',
          description: 'Choose from pre-made personalities',
          onTap: () => wizardController.setQuickMode(),
        ),
        
        SizedBox(height: 20),
        
        // Custom setup option
        SetupOptionCard(
          icon: Icons.tune_rounded,
          title: 'Custom Setup',
          description: 'Fully customize your companion',
          onTap: () => wizardController.setCustomMode(),
        ),
      ],
    );
  }
}
```

**Step 3a: Preset Selection (Quick Mode)**
```dart
class PresetSelectionStep extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.8,
      ),
      itemCount: PRESET_PROFILES.length,
      itemBuilder: (context, index) {
        final preset = PRESET_PROFILES[index];
        return PresetProfileCard(
          preset: preset,
          selected: wizardController.selectedPreset == preset,
          onTap: () => wizardController.selectPreset(preset),
        );
      },
    );
  }
}
```

**Step 3b: Custom Configuration (Custom Mode)**
```dart
class CustomConfigurationStep extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        children: [
          // Gender selection
          SectionHeader('Gender'),
          GenderSelector(
            selected: wizardController.gender,
            onChanged: (g) => wizardController.setGender(g),
          ),
          
          // Personality type
          SectionHeader('Personality Type'),
          PersonalityTypeSelector(
            selected: wizardController.personalityType,
            onChanged: (p) => wizardController.setPersonality(p),
          ),
          
          // Behavior style
          SectionHeader('Behavior Style'),
          BehaviorStyleSelector(
            selected: wizardController.behaviorStyle,
            onChanged: (b) => wizardController.setBehavior(b),
          ),
          
          // Trait sliders
          SectionHeader('Personality Traits'),
          TraitSlider(
            label: 'Affection',
            value: wizardController.affectionLevel,
            onChanged: (v) => wizardController.setAffection(v),
          ),
          TraitSlider(
            label: 'Playfulness',
            value: wizardController.playfulnessLevel,
            onChanged: (v) => wizardController.setPlayfulness(v),
          ),
          // ... more traits
          
          // Theme color
          SectionHeader('Theme Color'),
          ThemeColorPicker(
            selected: wizardController.themeColor,
            onChanged: (c) => wizardController.setThemeColor(c),
          ),
        ],
      ),
    );
  }
}
```

**Step 4: Name Your Companion**
```dart
class NameCompanionStep extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text('Give your companion a name'),
        SizedBox(height: 30),
        PremiumTextField(
          hintText: 'Enter name...',
          controller: wizardController.nameController,
          maxLength: 20,
        ),
        SizedBox(height: 20),
        Text('This name will be used in conversations', style: caption),
      ],
    );
  }
}
```

**Step 5: Confirmation**
```dart
class ConfirmationStep extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final profile = wizardController.buildProfile();
    return Column(
      children: [
        Text('Review Your Companion'),
        SizedBox(height: 30),
        
        // Preview card
        ProfilePreviewCard(profile: profile),
        
        SizedBox(height: 40),
        
        Row(
          children: [
            OutlinedButton(
              child: Text('Back'),
              onPressed: () => wizardController.previousStep(),
            ),
            Spacer(),
            PremiumButton(
              label: 'Create Profile',
              onPressed: () => _createProfile(context),
            ),
          ],
        ),
      ],
    );
  }
  
  Future<void> _createProfile(BuildContext context) async {
    final profile = await ProfileService.instance.createProfile(
      name: wizardController.nameController.text,
      gender: wizardController.gender,
      personality: wizardController.personalityType,
      behaviorStyle: wizardController.behaviorStyle,
      themeColor: wizardController.themeColor,
      traitLevels: {
        'affection': wizardController.affectionLevel,
        'playfulness': wizardController.playfulnessLevel,
        'jealousy': wizardController.jealousyLevel,
        'trust': wizardController.trustLevel,
        'dependency': wizardController.dependencyLevel,
      },
    );
    
    // Set as active profile
    await ProfileService.instance.setLastActiveProfileId(profile.id);
    await ProfileService.instance.setOnboardingCompleted();
    
    // Navigate to chat
    Navigator.of(context).pushReplacementNamed('/chat');
  }
}
```

#### Profile Selection Screen
```dart
class ProfileSelectionScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<AICompanionProfile>>(
        future: ProfileService.instance.getAllProfiles(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return LoadingIndicator();
          
          final profiles = snapshot.data!;
          
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                title: Text('Choose Your Companion'),
                floating: true,
              ),
              
              SliverPadding(
                padding: EdgeInsets.all(20),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      if (index == profiles.length) {
                        // Add new profile card
                        return CreateNewProfileCard(
                          onTap: () => Navigator.pushNamed(context, '/profile/wizard'),
                        );
                      }
                      
                      final profile = profiles[index];
                      return ProfileCard(
                        profile: profile,
                        onTap: () => _selectProfile(context, profile),
                        onEdit: () => _editProfile(context, profile),
                        onDelete: () => _deleteProfile(context, profile),
                      );
                    },
                    childCount: profiles.length + 1,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
  
  void _selectProfile(BuildContext context, AICompanionProfile profile) async {
    await ProfileService.instance.setLastActiveProfileId(profile.id);
    context.read<ActiveProfileProvider>().setProfile(profile);
    Navigator.pushReplacementNamed(context, '/chat');
  }
}
```

---

### 6. Integration with Existing Chat

#### Modified Chat Service
```dart
class ProfileChatService {
  Future<String> sendMessage({
    required String message,
    required AICompanionProfile profile,
    required List<ChatMessage> history,
  }) async {
    // Build profile-specific system prompt
    final systemPrompt = ProfileContextBuilder.buildSystemPrompt(profile);
    
    // Combine with existing consciousness layers
    final fullContext = '''
$systemPrompt

${MasterStateObject.instance.buildMasterContextBlock()}

// Chat history
${history.map((m) => '${m.role}: ${m.content}').join('\n')}
''';
    
    // Call Groq API with profile context
    final response = await ApiCall.groqChatCompletion(
      model: 'llama-3.3-70b-versatile',
      messages: [
        {'role': 'system', 'content': fullContext},
        {'role': 'user', 'content': message},
      ],
    );
    
    // Save to profile-specific chat history
    await _saveChatMessage(profile.id, message, response);
    
    return response;
  }
}
```

---

### 7. App Entry Point Logic

```dart
class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: FutureBuilder<String?>(
        future: _determineInitialRoute(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return SplashScreen();
          
          final route = snapshot.data!;
          return _buildInitialScreen(route);
        },
      ),
      routes: {
        '/onboarding': (context) => ProfileWizardScreen(),
        '/profile-selection': (context) => ProfileSelectionScreen(),
        '/chat': (context) => IntegratedChatScreen(),
        // ... other routes
      },
    );
  }
  
  Future<String?> _determineInitialRoute() async {
    await ProfileService.instance.initialize();
    
    // Check if user has completed onboarding
    final hasOnboarded = await ProfileService.instance.hasCompletedOnboarding();
    if (!hasOnboarded) {
      return '/onboarding';
    }
    
    // Check if user has any profiles
    final profiles = await ProfileService.instance.getAllProfiles();
    if (profiles.isEmpty) {
      return '/onboarding';
    }
    
    // Check if there's a last active profile
    final lastProfileId = await ProfileService.instance.getLastActiveProfileId();
    if (lastProfileId != null) {
      final profile = await ProfileService.instance.getProfile(lastProfileId);
      if (profile != null) {
        // Auto-load last profile and go to chat
        return '/chat';
      }
    }
    
    // Show profile selection
    return '/profile-selection';
  }
}
```

---

## ✅ Implementation Checklist

### Phase 1: Foundation (Week 1)
- [ ] Create data models (`AICompanionProfile`, enums)
- [ ] Create preset profiles array
- [ ] Set up SQLite database schema
- [ ] Implement `ProfileService` (CRUD operations)
- [ ] Implement `ProfileContextBuilder`
- [ ] Create `ProfileProvider` and `ActiveProfileProvider`

### Phase 2: UI Components (Week 2)
- [ ] Create wizard step widgets
- [ ] Create profile card widget
- [ ] Create personality/behavior selector widgets
- [ ] Create trait slider widget
- [ ] Create preset profile cards
- [ ] Create theme color picker

### Phase 3: Screens (Week 2-3)
- [ ] Build Profile Wizard Screen (5 steps)
- [ ] Build Profile Selection Screen
- [ ] Build Profile Customization Screen
- [ ] Build Profile Detail Screen
- [ ] Update First Launch Screen

### Phase 4: Integration (Week 3)
- [ ] Integrate profile system with existing chat
- [ ] Update `ApiCall` to use profile context
- [ ] Update chat provider to store per-profile history
- [ ] Add profile switching in app bar/drawer
- [ ] Update consciousness layers to respect profile settings

### Phase 5: Testing & Polish (Week 4)
- [ ] Test profile creation flow
- [ ] Test profile switching
- [ ] Test chat context with different profiles
- [ ] Add animations and transitions
- [ ] Add haptic feedback
- [ ] Test edge cases (delete last profile, etc.)
- [ ] Performance optimization

---

## 🎨 UI/UX Mockups

### Profile Card Design
```
┌─────────────────────────────┐
│   ┌───────────────────┐     │
│   │   [Avatar Image]  │     │
│   │     (Gradient)    │     │
│   └───────────────────┘     │
│                              │
│   ★ Zero Two                 │
│   Deredere • Romantic        │
│                              │
│   ❤️ Affection: 85          │
│   🎮 Playfulness: 90         │
│   💬 Last chat: 2h ago       │
│                              │
│   [Select]  [Edit]  [Delete] │
└─────────────────────────────┘
```

### Trait Slider Design
```
Affection Level          [  85  ]
├────────●───────────────────┤
0                           100

💕 Your companion is very affectionate
and loving in conversations.
```

---

## 🚀 Advanced Features (Future)

1. **Profile Sync** - Cloud backup of profiles
2. **Profile Sharing** - Export/import profile configs
3. **Voice Cloning** - Custom TTS per profile
4. **Avatar Upload** - Custom profile pictures
5. **Relationship Stats** - Track conversation quality per profile
6. **Profile Evolution** - Traits change over time based on interactions
7. **Multi-Profile Chat** - Group conversations with multiple AI profiles
8. **Profile Achievements** - Unlock special abilities per profile
9. **Seasonal Events** - Profile-specific events and surprises
10. **Memory Albums** - Save special moments per profile

---

## 📝 Notes

- Each profile has independent chat history
- Profiles can evolve traits over time
- System respects existing personality engine
- Profiles integrate with all consciousness layers
- Easy to extend with new personality types
- Preset profiles provide quick onboarding
- Custom profiles allow full personalization

---

**This is a complete, production-ready plan ready for implementation!** 🎉
