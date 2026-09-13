# Comprehensive Architecture Plan: Total Persona Integration

This document outlines the detailed, step-by-step architecture for making the ENTIRE application react dynamically to the currently selected AI profile. The goal is that when you switch from "Zero Two" to "Mikasa" (or a Custom AI), the **entire app's visual identity** transforms to match that character. 

It is not just the background—every contextual image, gif, and notification in the app will become tailored to the selected Waifu.

---

## 1. Onboarding & The "Switch" Button
**The User Flow:**
1. **First Launch (Ask Once):** During the initial app onboarding, the user will be asked exactly *once* to pick their default AI Companion (Zero Two, Mikasa, Rem, etc.) or create a Custom one.
2. **The Switch Button:** On the main screen (or profile page), there will be a highly visible, dedicated "Switch Companion" button. Clicking this button will open the Profile/Companion Selection page, allowing the user to completely transform the app's theme and AI at any time.

---

## 2. Total Asset Overhaul (The Folder Structure)
Currently, the app is hardcoded with Zero Two images everywhere. We will restructure the codebase so that every character has a complete "Theme Pack" of assets.

You (the user) will need to collect images/gifs for these folders:

* `assets/img/zero_two/`
  * `avatar.jpg` (For chat icons & push notifications)
  * `bg.jpg` (Main app wallpaper)
  * `sleep.gif` (Image shown during Sleep Mode)
  * `greeting.gif` (Image shown on startup/welcome)
* `assets/img/mikasa/` (And Rem, Celty, Levi, etc.)
  * *Needs the exact same matching file names (`avatar.jpg`, `bg.jpg`, `sleep.gif`, etc.)*

> **Note on Custom Personas:** For a Custom AI, the app will use the image the user uploaded from their gallery for the background and avatar, and gracefully hide or fall back to a generic UI for specific gifs like "sleep mode".

---

## 3. Dynamic UI Engine
We will implement a dynamic rendering engine that listens to the active persona.

**Detailed Implementation:**
1. **Update `CompanionPreset` Model:**
   Add fields for all contextual assets (e.g., `backgroundAsset`, `sleepAsset`).
2. **Update Widgets (WaifuBackground, SleepModePage, etc.):**
   Instead of hardcoding `Image.asset('assets/img/zero_two_sleep.gif')`, the widgets will read from the `ChatProvider`. 
   * *Example Logic:* `Image.asset(activePersona.sleepAsset)`
3. **Animations:** Add `AnimatedSwitcher` to all main images so that when the user clicks the "Switch Companion" button, the entire app elegantly cross-fades into the new character's identity.

---

## 4. Notification & Mail System 
1. **Dynamic Titles:**
   In the Notification Service, instead of the title being "Anime Waifu", we will inject `activePersona.name` (e.g., **"Mikasa Ackerman"**).
2. **Dynamic Icons (Android & iOS):**
   * We will use `ByteArrayAndroidBitmap` to convert the character's `avatar.jpg` into the actual notification icon that appears in the system tray.
   * Notifications will literally look like you are getting a text message from that specific character.

---

## Action Items: What YOU (the User) Can Do Right Now
Since no code has been written for this deep integration yet, here is what you can do to prepare:

1. **Gather the Theme Packs:** Start finding the best images AND GIFs for your characters (Zero Two, Rem, Celty, Mikasa, Levi). 
2. **Organize Them:** Put them in their respective folders in `assets/img/`. Make sure you standardize the names (e.g., every folder needs a `bg.jpg`, an `avatar.jpg`, a `sleep.gif`, etc.).
3. **Wait for Implementation:** Once you have the folders populated, we will code the "Switch Companion" button and the Dynamic Engine to hook it all together!
