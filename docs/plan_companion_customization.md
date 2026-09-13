# Implementation Plan: Custom AI Companion & Profile Flow

## Goal Description
The user wants to transform the app from being strictly locked to "Zero Two" by default, into a dynamic platform where users can either stick with the default Zero Two persona OR create a fully customized AI companion from scratch. This custom AI companion needs its own Name, Gender, Relationship, and Personality traits, and a new unique AI instance is created for that user. This choice will be integrated directly into the new user Profile Setup flow, and also made available to existing users.

## User Review Required
> [!IMPORTANT]  
> **The App's Identity:** The app is currently called "O2 Anime Waifu App" and relies heavily on Zero Two images (like the chat background and profile pictures). If a user creates a custom AI named "Alex" (Male, Best Friend), the UI will still have Zero Two pictures unless we allow them to upload a custom avatar. 
> *For this plan, I will include a basic Custom Avatar placeholder or image picker for custom personas so it doesn't look weird!*

> [!CAUTION]  
> **Chat History:** When a user changes their AI Companion from Zero Two to a completely new Custom Persona, the existing chat history might look confusing (since the AI suddenly changes personality). Should we clear the chat when the companion changes, or just let the chat continue? *I will leave the chat intact for now, but the new persona will take over immediately.*

## Proposed Changes

---
### 1. Data Models & State (`lib/models/`, `lib/core/`)
We need a structured way to save Custom Personas.

#### [NEW] `lib/models/custom_persona.dart`
- Create a `CustomPersona` class containing: `id`, `name`, `gender`, `relationship`, `traits` (List of strings), and `backstory`.
- Include `toJson()` and `fromJson()` methods for storage.

#### [MODIFY] `lib/core/constants.dart` & `lib/services/prefs_cache.dart`
- Add a new key: `PrefsKeys.customPersonasList = 'custom_personas_list'`.
- Add helper methods in `PrefsCache` to save/load the list of custom personas.

---
### 2. LLM System Prompt Injection
We need the AI to actually behave like the created persona.

#### [MODIFY] `lib/core/system_prompt_builder.dart`
- Intercept the system prompt generation. If `PrefsKeys.selectedPersona` matches a custom persona ID, replace the "You are Zero Two..." prompt with a dynamic one:
  ```text
  "You are {Name}, my {Relationship}. Your gender is {Gender}. 
  Your core personality traits are: {Traits}. 
  {Backstory}. 
  Always stay in character. Never break the fourth wall."
  ```

---
### 3. The Customization UI (`lib/screens/utilities/`)
We will create a dedicated screen for building the AI, which can be called from Onboarding or Settings.

#### [NEW] `lib/screens/utilities/companion_builder_page.dart`
- A sleek, multi-step wizard to build the AI:
  - **Step 1:** Name & Gender (Male / Female / Non-Binary / AI).
  - **Step 2:** Relationship (Wife, Husband, Girlfriend, Boyfriend, Best Friend, Mentor, Sibling).
  - **Step 3:** Personality Traits (Multi-select chips: Shy, Flirty, Strict, Protective, Caring, Yandere, Deadpan, etc.).
  - **Step 4:** Custom Backstory (Optional text field).
- Saves the resulting `CustomPersona` and sets it as the active `selectedPersona`.

---
### 4. Onboarding Integration
We will modify the new user flow to include the companion selection.

#### [MODIFY] `lib/screens/utilities/profile_setup_page.dart`
- Restructure the UI into two main phases (tabs or sequential pages):
  - **Phase 1: Your Profile** (Current logic: Name, Gender, DOB).
  - **Phase 2: Your AI Companion**.
- Phase 2 will display large selectable cards:
  - Card A: **Zero Two (Default)**.
  - Card B: **Create Custom AI**. (Tapping this opens the `companion_builder_page.dart`).

---
### 5. Settings Integration
Existing users need a way to access this without going through onboarding.

#### [MODIFY] `lib/screens/utilities/main_settings.dart`
- In the "Persona & AI Behavior" section, replace the simple string dropdown with a "Manage AI Companion" button that opens `companion_builder_page.dart`, allowing them to swap between Zero Two and their Custom AI at any time.

## Verification Plan

### Manual Verification
1. **New User Flow:** Log out (or clear data), log in, and verify the new 2-phase onboarding screen appears.
2. **Custom AI Creation:** Select "Create Custom AI", fill out the wizard (e.g., Name: "Kael", Gender: "Male", Relationship: "Mentor").
3. **Chat Testing:** Open the chat and say "Who are you and what is our relationship?". Verify the AI responds exactly as the custom persona (e.g., "I am Kael, your mentor...").
4. **Settings Swap:** Go to settings, swap back to "Zero Two", and verify the AI reverts to her normal personality.
