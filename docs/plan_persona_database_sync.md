# Implementation Plan: Database Sync & Persona-Specific Chat History

## Goal Description
Currently, all custom AI creations and persona selections are saved locally on the device (using `SharedPreferences`). Additionally, all chat history is stored "user-wise" (one massive chat per user in `chats/{uid}`). 
The goal of this architectural shift is to:
1. **Sync Custom Personas to Firestore**: So if a user logs in on a new device, all their custom AI creations and their selected companion are perfectly restored.
2. **Separate Chat History by Persona**: If you talk to Zero Two, you get your Zero Two chat history. If you switch to Mikasa, the screen clears and loads your Mikasa chat history. Each AI companion gets its own isolated memory and conversation stream.

## User Review Required
> [!WARNING]  
> **Data Migration for Existing Chats:** Since all existing users currently have their chat history stored in the generic `chats/{uid}` document, we need a strategy for what happens to those messages. 
> *Recommendation:* When this update goes live, we automatically migrate the user's existing `chats/{uid}` history into their currently selected default persona (e.g., `chats/{uid}_zero_two`).

## Proposed Changes

---
### 1. Firestore Database Structure Updates

#### [MODIFY] `lib/services/database_storage/firestore_service.dart`
We will introduce new database collections and paths.
- **Custom Personas Sync:**
  Add methods `saveCustomPersona(CustomPersona persona)` and `loadCustomPersonas()`.
  *Path:* `users/{uid}/custom_personas/{personaId}`
- **Active Persona Sync:**
  Update `saveSettings()` to ensure the `selectedPersonaId` is pushed to Firestore.
- **Chat History Separation:**
  Modify `loadChatHistory()` and `saveMessage()` to accept a `personaId`.
  *Old Path:* `chats/{uid}`
  *New Path:* `chats/{uid}_{personaId}` (e.g., `chats/USER123_mikasa`)

---
### 2. State Management & Loading Logic

#### [MODIFY] `lib/core/providers/chat_provider.dart`
- Currently, `ChatProvider` holds `messages` and `pastMessages`. 
- We will add a method `switchPersona(String newPersonaId)`.
- When called, it will:
  1. Clear `messages` and `pastMessages`.
  2. Set `isBusy = true`.
  3. Fetch the specific chat history for `newPersonaId` from `FirestoreService`.
  4. Repopulate the chat UI.

#### [MODIFY] `lib/screens/utilities/companion_selection_page.dart`
- Instead of just saving the selection to `SharedPreferences`, this page will:
  1. Push the new custom character to Firestore if created.
  2. Call `ChatProvider.switchPersona(id)` when a character is selected.
  3. Wait for the new chat history to load before closing the settings sheet.

---
### 3. Updating the Main Chat UI

#### [MODIFY] `lib/main.dart` & `lib/screens/chat/integrated_chat_screen.dart`
- We need to ensure that when `ChatProvider.switchPersona()` is triggered, the chat list perfectly rebuilds.
- Add a loading indicator in the center of the chat screen that appears while the new persona's history is being pulled from Firestore.

## Verification Plan

### Manual Verification
1. **Database Sync Test:** Create a custom AI named "Alex". Uninstall the app or clear data. Log back in. Verify "Alex" is pulled from Firestore and appears in the Custom list.
2. **Chat Isolation Test:** 
   - Talk to Zero Two (send "Hi Zero Two").
   - Open Settings -> Switch to Mikasa. 
   - Verify the chat clears. Send "Hi Mikasa".
   - Switch back to Zero Two. Verify "Hi Zero Two" is still there, but "Hi Mikasa" is not.
