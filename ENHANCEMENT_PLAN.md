# O2 Anime Waifu App — Long-Term Future Enhancement Backlog

## How to read the checkboxes

| Marker | Meaning |
| --- | --- |
| `[ ]` | Not started. |
| `[~]` | Partially done. The HTML comment records what landed and what is still open. |
| `[x]` | Done. The HTML comment records how. |

Notes are kept inline and terse on purpose — this file stays the living backlog, not a
historical changelog. Detail belongs in commit history or release notes.

## Product enhancement backlog

### Priority 1 — High impact / near-term
- [x] P7 — Create stronger habit-building loops for daily routine, wellness, and companionship features.  
  <!-- HabitLoopService ships three daily loops (morning check-in, hydration counter, evening reflection) with once-per-day claim-before-grant rewards and per-loop streaks; gratitude + evening wind-down rituals added; state rolls at local midnight; unit-tested. -->

### Priority 2 — Medium impact / next wave
- [x] P19 — Add more personalized suggestions for wellness, routines, and daily tasks.  
  <!-- Daily goals now also derive from real wellness state (hydration/mood/sleep via WellnessSnapshot) and onboarding interests, in priority order; deterministic within a day and unit-tested. -->
- [x] P30 — Improve personalization around lifestyle choice, interests, and AI preferences.  
  <!-- Interests collected at onboarding (user_interests_v1) and bias the daily-goal pool; the previously write-only tone preference is now read by both PersonaProvider and SystemPromptBuilder as a tone directive at a fixed insertion point. -->
- [x] P31 — Add more rich digital companion rituals and daily interactive moments.  
  <!-- Added: daily-loops card (hydration counter + streak badges), gratitude moment (5 pt once/day, edits never re-pay), and hour-aware evening wind-down card linking breathing. Streak/sleep honesty kept. -->

### Priority 3 — Strategic / future roadmap

## Code enhancement backlog

### Architecture & maintainability
- [x] C3 — Remove legacy patterns and duplicate logic across screens and widgets.    
  <!-- Earlier: colliding streak keys migrated; dead onboarding flow deleted; duplicate achievement service removed. This wave: deleted 4 unreferenced duplicate screens (wellness/sleep_tracking, meditation_guide, hydration_nutrition + timemachine/time_machine), deleted 2 admin dupes (cloud_sync, discord_integration), rewired app_router/features_hub/comprehensive_features_hub, removed orphaned timemachine directory. Still open: focus/pomodoro/sleep-mode/relationship advice-vs-coach pairs (both routed, intentionally kept). -->
- [~] C10 — Reduce “god object” patterns inside central services and controllers.  
  <!-- ChatSendCoordinator + ChatControllerDelegateMixin are now actually adopted by _ChatHomePageState: send pipeline, composer/scroll/particle hooks and optimistic send lifecycle are coordinator-driven; duplicated pure helpers and dead copies removed. Still open: voice/wake-word, proactive, assistant-mode and lifecycle orchestrations in _ChatHomePageState. -->


## Additional future ideas

- [ ] F1 — Add premium seasonal subscriptions and membership variations.
- [ ] F2 — Increase content depth across story, memory, and relationship arcs.
- [ ] F3 — Build a smarter home-screen assistant with adaptive context-aware cards.
- [ ] F4 — Add richer user customization options for bios, personality, and visual style.
- [ ] F5 — Expand app replay and memory recap experiences after key events.
- [ ] F6 — Improve voice-first interactions and conversational continuity.
- [ ] F7 — Add lifestyle coaching and adaptive planning features driven by user patterns.
- [ ] F8 — Create deeper companion-based productivity and habit recommendations.
- [ ] F9 — Add cross-feature storytelling and progression for user-owned journeys.
- [ ] F10 — Expand app support for more device categories and edge-case usage scenarios.
- [ ] F11 — Improve smart recommendations for app actions and lifestyle suggestions.
- [ ] F12 — Add richer in-app help, guided tours, and contextual prompts.
- [ ] F13 — Expand event-driven personalized notifications and smarter timing.
- [ ] F14 — Add new personal dashboard views for trends, growth, and engagement.
- [ ] F15 — Improve social proof and referral UX for retention growth.
- [ ] F16 — Create more immersive “daily life companion” moments in the home screen.
- [ ] F17 — Add stronger emotional continuity for app sessions and repeated engagement.
- [ ] F18 — Expand feature storytelling to make the app feel more alive and surprising.
- [ ] F19 — Improve observability across premium and non-premium experiences.
- [ ] F20 — Add dynamic content refresh patterns for fresh experiences without clutter.
- [ ] F21 — Add personalized daily highlights based on actions, habits, and user preferences.
- [ ] F22 — Improve AI-generated action suggestions and present them more elegantly in app UI.
- [ ] F23 — Increase quality of companion memory recall for more natural user interactions.
- [ ] F24 — Improve theme and visual identity flexibility for user customization.
- [ ] F25 — Add smarter user segmentation for experiment-driven product improvements.
- [ ] F26 — Improve app teaching moments around premium features and AI behavior.
- [ ] F27 — Add richer user-generated personalization tools and content curation.
- [ ] F29 — Create more granular user controls for interaction frequency and interruptions.
- [ ] F30 — Develop stronger context-aware prompts and assistant nudges.
- [ ] F31 — Add deeper analytics around which features drive emotional connection and retention.
- [ ] F32 — Improve app accessibility for users with different device and interaction needs.
- [ ] F33 — Review and modernize long-tail features for maintainability and reliability.
- [ ] F34 — Add smarter system-level backups and restore support for user data.
- [ ] F35 — Improve support for more realistic and adaptive AI-role behavior.
- [ ] F36 — Expand experience design around daily rituals and emotionally resonant moments.
- [ ] F37 — Improve use of local intelligence for faster app experiences.
- [ ] F38 — Add more flexible content pacing and less intrusive prompt patterns.
- [ ] F39 — Improve user confidence in the app through clearer status and transparency cues.
- [ ] F40 — Expand premium feature packaging and progressive enhancement paths.
- [ ] F41 — Add stronger safeguards around app stability during heavy AI and sync operations.
- [ ] F42 — Improve retention for returning users with personalized engagement reminders.
- [ ] F43 — Build more data-informed feature prioritization based on app usage patterns.
- [ ] F44 — Add richer educational moments for companion features and app concepts.
- [ ] F45 — Improve day-to-day companion relatability and behavior depth.
- [ ] F46 — Review onboarding conversion and reduce drop-off in key setup flows.
- [ ] F48 — Expand user trust through better clarity on what AI is doing and why.
- [ ] F49 — Add more advanced personalization for lifestyle and routine suggestions.
- [ ] F50 — Improve app feedback culture through stronger positive reinforcement loops.

## Suggested future planning workflow

1. Pick one high-priority product item and one engineering item together.
2. Validate user value, technical risk, and expected effort before starting implementation.
3. Break large items into smaller milestones with measurable outcomes.
4. Keep this file as the living backlog, not a historical completion log.
5. Review backlog priorities monthly and adjust based on usage and product direction.
6. Maintain a balance between user value, technical debt reduction, and future innovation.

## Notes

- This backlog is meant for future enhancement work only.
- Completed fixes should live in commit history or release notes, not in this roadmap.
- The next useful step is to prioritize the top 3 product items and the top 3 code items for the next sprint.
- The list can continue growing over time as new features, experiments, and opportunities surface.


## Additional expansion backlog (continued)

### Product ideas continued
- [x] P56 — Add deeper companion mood and relationship progression arcs.
  <!-- Companion mood is user-selectable per profile and changes reply tone. Successful chat days advance cumulative familiarity stages; stage-specific guidance enters the prompt and profile details show stage progress. Progress never decays during breaks. -->
- [~] P57 — Add richer long-term memory summaries and reflective moments.
  <!-- Memory Explorer now offers a deterministic, on-device reflection using up to three user-saved facts and invites review/update. AI-generated long-term summaries remain open. -->
- [x] P58 — Add AI-generated user life recaps with positive emotional framing.
  <!-- Memory Explorer can generate a grounded, positive recap on demand after explicit consent. It sends up to 12 sanitized saved notes, excludes obvious credentials/contact/payment identifiers, omits chat transcripts and companion context, and keeps the result only in page memory. -->
- [x] P59 — Add custom user journeys for daily rituals, wellness, and leisure.
  <!-- Daily Rituals now lets users choose/edit a seven-day path from ritual, wellness, or leisure starters; the title and all seven steps are user-editable and persisted locally. Dated check-ins are idempotent and grant no points or streak credit. Malformed-storage, persistence, date progression, completion, and clear behavior are covered by four focused tests. -->
- [x] P60 — Improve personalization for entertainment and content recommendations.
  <!-- Anime discovery has a saved, editable For You genre lane; Romance/Action/Fantasy now use Jikan genre filters rather than title search. Anime and manga watchlist items retain optional genre tags, and their trending shelves rank by the user's saved genre frequency without hiding untagged titles. Legacy watchlist entries remain readable; mocked API and watchlist-ranking tests pass. -->
- [x] P61 — Add deeper interaction loops for voice-based companions and assistant usage.
  <!-- Voice Mode now starts only after an explicit tap, supports pause/resume, retry after surfaced microphone errors, and explicit session end. Auto-relisten now resumes after spoken replies and actually pauses capture when disabled. Turns are retained for both injected and built-in AI handlers. Four fake-audio service tests cover turn playback, auto-relisten, pause/resume, permission failure/retry, and session teardown. -->
- [x] P62 — Add more meaningful trigger-based celebrations for user milestones.
  <!-- Chat now listens to the persisted affection milestone and level-up events. Point milestones show the existing celebration dialog once when crossed; level advances show a contextual level-up notice. Removed the separate legacy threshold popup to prevent duplicate celebrations. Affection milestone tests pass. -->
- [x] P63 — Create deeper reward structures for learning, consistency, and growth.
  <!-- Learning now has visible recommendation start/finish actions with a deduplicated 10-point session reward, editable path modules with 5-point completion rewards and a 15-point path-completion bonus, plus the existing per-day habit-loop consistency rewards. Focused tests verify exactly-once session and module/path payouts; targeted analysis passes. -->
- [x] P64 — Improve emotional intelligence in companion responses and prompts.
  <!-- The live chat prompt now receives a tentative, ephemeral tone hint from the latest user message. It guides supportive responses for possible sadness, frustration, and worry, and natural mirroring for positive or playful cues; it explicitly avoids diagnosis, escalation, pressure, and persistence of the inferred label. Three focused tests and targeted analysis pass. -->
- [ ] P65 — Add more life simulation depth around routines, events, and calendars.
- [x] P66 — Add choices that influence progression and relationship arcs over time.
  <!-- Companion profiles now let users select a gradual, playful, supportive, or reflective relationship arc. The choice persists in profile traits and changes both full and shared conversation prompts while active-chat-day stage progression remains cumulative and break-safe. Profile storage/prompt tests and targeted analysis pass. -->
- [x] P67 — Create personalized summaries after engagement streaks and weekly growth.
  <!-- Successful chat days now persist as a bounded, deduplicated 365-day date history per companion profile. Profile details show a seven-day engagement summary, compare it with the previous week, and mention only streaks derived from real dates; no missed-day guilt or fabricated statistics. Date summary tests and targeted analysis pass. -->
- [x] P68 — Improve contextual reminders around tasks, habits, and emotional check-ins.
  <!-- User-requested reminders now persist a task, habit, or emotional-check-in context and use matching notification copy. Emotional check-ins are framed as user-planned and pressure-free; legacy stored reminders default to task context. AI action instructions accept the optional context while voice commands retain the task default. Three focused tests and targeted analysis pass. -->
- [ ] P69 — Add richer relationship streams with evolving personality states.
- [ ] P70 — Expand opportunities for user-driven customization and self-expression.
- [ ] P71 — Improve UX for new users exploring different app modes and features.
- [ ] P72 — Add richer event-like moments into the app’s home-screen experience.
- [ ] P73 — Build stronger emotional continuity from one app session to the next.
- [ ] P74 — Add micro-interactions that make the app feel alive and attentive.
- [ ] P75 — Improve user understanding of AI companion capabilities and limits.
- [ ] P76 — Add more proactive suggestions that match real behavior and routines.
- [ ] P77 — Add deeper world-building and storytelling integrations across features.
- [ ] P78 — Expand content generation with stronger quality and emotion-aware tone.
- [ ] P79 — Improve habit tracking loops that connect to companion experiences.
- [ ] P80 — Add more premium experiences focused on personalization and exclusivity.
- [ ] P81 — Add more adaptive event systems tied to dates, moods, and schedules.
- [ ] P82 — Add companion voice and interaction variations for different emotional states.
- [ ] P83 — Strengthen time-based engagement triggers and recurring assistant nudges.
- [ ] P84 — Improve product storytelling in onboarding and feature discovery.
- [ ] P85 — Add more realistic progression for user unlockables and collections.
- [ ] P86 — Improve app value for users who engage daily versus infrequently.
- [ ] P87 — Expand how the app responds to different user lifestyles and routines.
- [ ] P88 — Add more transparent feedback loops to help users understand app actions.
- [ ] P89 — Create more premium-sounding micro-interactions and polished surfaces.
- [ ] P90 — Add deeper content curation around art, stories, reminders, and routines.
- [ ] P91 — Add better user control for AI output style and companion tone.
- [ ] P92 — Improve companion presence during idle moments and subtle background experiences.
- [ ] P93 — Add layered progression and unlocks that reward sustained engagement.
- [ ] P94 — Improve retention loops around habit streaks, rituals, and personal goals.
- [ ] P95 — Expand companion experiences for different use cases and lifestyle preferences.

### Code ideas continued
- [~] C118 — Improve release readiness checks and validation for app updates.
  <!-- Forced all 616 Gradle tasks for :app:compileReleaseJavaWithJavac, then assembled the complete release APK successfully (1532 tasks; 5m54s). The dev-only integration_test registrant entry was filtered before Java compilation. Broader release readiness and upgrade validation remain open. -->
- [ ] C119 — Add stronger support for feature toggling and safe rollout management.
- [ ] C120 — Improve developer experience with better app diagnostics and logs.
- [ ] C121 — Review code duplication in UI and service layers.
- [ ] C122 — Improve maintainability of scheduler and background service logic.
- [ ] C123 — Add better benchmarking and monitoring for slow screens.
- [~] C124 — Audit and clean up stale feature flags and dead code paths.
  <!-- Removed unreachable chat background-notification, chat-clear, notification-clear and obsolete helper/type-alias paths from chat_home_page.dart. The repository-wide dead-path audit remains open. -->
- [ ] C125 — Improve process-safety of app state on app resume or restore.
- [ ] C126 — Add operational tests for common app flows under recovery conditions.
- [ ] C127 — Improve user-level feature resilience when network or storage is unstable.
- [ ] C128 — Add stronger coupling documentation for AI services and app state.
- [ ] C129 — Improve consistency in naming, folder structure, and ownership.
- [ ] C130 — Add better review and maintenance workflow for legacy modules.

### Future ideas continued
- [ ] F51 — Add richer feature discovery through onboarding cards and guided tours.
- [ ] F52 — Add more personalized system prompts that better match user preferences.
- [ ] F53 — Improve companion memory recall and per-user personalization depth.
- [ ] F54 — Add improved UI hints and context for premium value.
- [ ] F55 — Create more interactive and narrative reward scenes.
- [ ] F56 — Improve trend dashboards and user growth insights.
- [ ] F57 — Expand app versioning and experimentation strategy for all major modules.
- [ ] F58 — Add more feature branching for different user archetypes.
- [ ] F59 — Improve in-app educational content for advanced features and AI capabilities.
- [ ] F60 — Add deeper accessibility improvements across key user journeys.
- [ ] F61 — Review how app components work together during multi-feature usage.
- [ ] F62 — Add smarter disruption management for notifications and interruptions.
- [ ] F63 — Improve support for user-generated custom scenes and mood states.
- [ ] F64 — Add more stable ways to restore state after unexpected app restarts.
- [ ] F65 — Review and improve retention for low-engagement users.
- [ ] F66 — Add richer local personalization options for app visuals and interactions.
- [ ] F67 — Improve support for segmented roadmap planning and release trains.
- [ ] F68 — Strengthen quality checks for design consistency across feature surfaces.
- [ ] F69 — Add richer exploratory flows for new app features and categories.
- [ ] F70 — Improve behavior modeling across time, mood, and user rhythms.
- [ ] F71 — Add deeper automation around reminder timing and follow-up nudges.
- [ ] F72 — Improve the quality of in-app summaries and recaps for users.
- [ ] F73 — Add more direct product experiments for feature preference and adoption.
- [ ] F74 — Review and improve app stability during long-running sessions.
- [ ] F75 — Expand monetization experimentation while preserving product trust.
- [ ] F76 — Add stronger privacy-aware personalization controls.
- [ ] F77 — Improve cross-feature prompts and user guidance in the app.
- [ ] F78 — Add more polished transitions between assistant activities and app actions.
- [ ] F79 — Add deeper emotional mapping across app events and companion moments.
- [ ] F80 — Improve offline-first behavior for more reliable app usage.

### Stretch backlog
- [ ] S1 — Build a full roadmap board with tags, effort, and release buckets.
- [ ] S2 — Add more operational metrics for engagement and feature success.
- [ ] S3 — Review and improve competitive feature comparisons for product direction.
- [ ] S4 — Add user story mapping for every major app experience.
- [ ] S5 — Expand quality checks and design review loops for new features.
- [ ] S6 — Build a stronger product knowledge base for future contributors.
- [ ] S7 — Create more detailed release notes and milestone summaries.
- [ ] S8 — Add more user support and feature education content.
- [ ] S9 — Improve the process for roadmapping, prioritization, and periodic review.
- [ ] S10 — Expand experimentation for discovery and retention improvements.


## Exhaustive issue inventory

This section is a broader product + engineering catch-all inventory for the app. It intentionally covers UI, backend, reliability, performance, platform readiness, security, privacy, testing, analytics, and future product quality.

### UI / UX issue inventory
- [ ] UI-001 — Fix inconsistent spacing and alignment across screens.
- [ ] UI-002 — Normalize typography scale and text hierarchy across the app.
- [ ] UI-003 — Standardize button states, disabled states, hover/tap feedback, and focus indicators.
- [~] UI-004 — Improve empty states across all feature screens.    
  <!-- Daily ritual and voice-clone replace invented data with honest empty/notice states. This wave: audited data_vault/secret_notes/notes_pad/watchlist/photo_memory_album/life_search — all already had honest empty states; added a static-height notice for travel_planner destinations and fixed manga_section_page's silent SizedBox.shrink() source strip. Still open: the remaining feature screens. -->
- [ ] UI-005 — Fix inconsistent card styles and glass/overlay surfaces.
- [ ] UI-006 — Improve responsive layouts on tablets, foldables, and varied screen sizes.
- [ ] UI-007 — Ensure all tap targets meet accessibility sizing guidelines.
- [ ] UI-008 — Improve scroll inertia and list smoothness for long content views.
- [ ] UI-009 — Eliminate screen jumps caused by async loading and delayed data.
- [ ] UI-010 — Reduce jarring transitions between states and pages.
- [ ] UI-011 — Improve visual consistency in launcher widgets and home panels.
- [ ] UI-012 — Prevent text clipping and truncated labels in dynamic content.
- [ ] UI-013 — Fix inconsistent padding around icons, headers, and action rows.
- [ ] UI-014 — Improve state transitions between loading, error, empty, and success.
- [ ] UI-015 — Add graceful fallback UI for missing media and unavailable data.
- [ ] UI-017 — Improve feedback when a user interacts with an unavailable feature.
- [ ] UI-018 — Standardize modal behavior and dismiss interactions.
- [ ] UI-019 — Improve menu and navigation clarity across nested app flows.
- [ ] UI-020 — Fix stale or incorrect labels in settings, analytics, and dashboard screens.
- [ ] UI-021 — Reduce motion overload during repeated app interactions.
- [ ] UI-022 — Fix visual imbalance introduced by oversized or too-light text.
- [ ] UI-023 — Improve deep-link and route navigation feedback.
- [ ] UI-024 — Add clearer context and states in long-running background actions.
- [ ] UI-025 — Improve error presentation so users understand what failed and why.
- [ ] UI-026 — Ensure all forms and settings screens have clear validation and save states.
- [ ] UI-027 — Review app color contrast across all themes and modes.
- [ ] UI-028 — Improve dark-mode and light-mode consistency for all widgets.
- [ ] UI-029 — Standardize iconography and status semantics across app features.
- [ ] UI-030 — Fix duplicate or confusing action labels in complex screens.
- [ ] UI-031 — Improve dynamic card ordering and sorting consistency.
- [ ] UI-032 — Ensure long text strings render without layout overlap.
- [ ] UI-033 — Improve error toast/snackbar placement and readability.
- [ ] UI-034 — Ensure confirm/cancel actions are visually distinct and consistent.
- [ ] UI-035 — Review all widget sizing for accessibility and readability.
- [ ] UI-036 — Improve app feel while idle and while running background tasks.
- [ ] UI-037 — Add better context for feature unlocks and premium entitlements.
- [ ] UI-038 — Improve interactive feedback in launcher widgets and quick actions.
- [ ] UI-039 — Fix inconsistent naming and copy across app flows.
- [~] UI-040 — Clean up stray debug UI, placeholder text, and unfinished widgets.  
  <!-- Cleared the six empty-`onTap` settings controls, the dead "Clear chat"/"Clear cache" snackbars, and 7 permanently-zero record counters. This wave: deleted the 0-byte root junk files Get/Process/Run; replaced the placeholder UID in privacy_controls_screen with the real Firebase Auth uid + signed-out handling; resolved all 18 stale dispose TODOs in premium_drawer/premium_chat_bubble (all already disposed; TODOs removed); added dispose regression tests. Remaining `TODO(i18n)` placeholders (676) still open. -->

### App state and lifecycle issue inventory
- [ ] APP-001 — Fix stale app state after lifecycle resume and background return.
- [ ] APP-002 — Review timers and subscriptions for lifecycle cleanup.
- [ ] APP-003 — Prevent duplicate event subscriptions after screen rebuilds.
- [ ] APP-004 — Improve state restoration after process shutdown and restore.
- [ ] APP-006 — Prevent duplicate network or sync triggers in lifecycle edge cases.
- [ ] APP-007 — Remove resurrected or stale listeners on screen disposal.
- [ ] APP-008 — Improve state resilience when data refresh occurs while user is editing state.
- [ ] APP-009 — Fix screen flicker when async data arrives after a prior request.
- [ ] APP-010 — Ensure all resources are canceled properly during app exit.
- [ ] APP-011 — Review app-wide state transitions during startup and cold boot.
- [ ] APP-012 — Fix partial state writes and inconsistent screen state after errors.
- [ ] APP-013 — Standardize loading and retry flows for all asynchronous origins.
- [ ] APP-014 — Improve app behaviour when platform services are temporarily unavailable.
- [ ] APP-015 — Review all async operations for race conditions and stale callbacks.
- [ ] APP-016 — Improve initialization order across dependencies and platform services.
- [ ] APP-017 — Fix content duplication caused by repeated refresh operations.
- [ ] APP-018 — Ensure all stateful widgets reset on route changes correctly.
- [ ] APP-019 — Review widget disposal and subscription cleanup in all major screens.
- [ ] APP-020 — Prevent memory growth caused by long-lived event listeners.

### Data storage and persistence issue inventory
- [ ] DATA-001 — Audit local storage for stale or orphaned values.
- [ ] DATA-002 — Improve migration safety for stored preferences and models.
- [ ] DATA-003 — Validate app data after schema upgrades and version changes.
- [ ] DATA-004 — Fix inconsistent writes for preferences and cache entries.
- [ ] DATA-005 — Review concurrency for writes to shared settings and local DB state.
- [ ] DATA-006 — Add logging for failed persistence and corrupted cache reads.
- [ ] DATA-008 — Clean up duplicate data entries across local caches.
- [ ] DATA-009 — Add stronger guards around malformed or partial cached responses.
- [ ] DATA-010 — Ensure background sync does not overwrite newer user actions.
- [ ] DATA-011 — Add version-aware migration flows for user preferences and profile state.
- [ ] DATA-012 — Review local DB indexes for performance and correctness.
- [ ] DATA-013 — Improve cleanup policies for old caches and stale user data.
- [ ] DATA-014 — Add stronger validation for persisted JSON objects and nested maps.
- [ ] DATA-015 — Prevent inconsistent cross-device state after sync conflicts.
- [ ] DATA-017 — Review app storage behavior under low disk or restricted device conditions.
- [ ] DATA-018 — Ensure app state can recover gracefully from partial unsaved data.
- [ ] DATA-019 — Improve data retention policies for logs, temp files, and caches.
- [ ] DATA-020 — Reduce risk of corruption from interrupted writes and app restarts.

### Networking and integration issue inventory
- [ ] NET-001 — Review all network calls for timeout, retry, and offline handling.
- [ ] NET-002 — Add centralized error handling for HTTP and platform integration failures.
- [ ] NET-003 — Guard all API responses against malformed or unexpected payloads.
- [ ] NET-004 — Improve retry logic for flaky network conditions.
- [ ] NET-005 — Review all background sync jobs for duplicate execution.
- [ ] NET-006 — Fix race conditions during refresh and sync tasks.
- [ ] NET-007 — Add clearer offline and degraded service behavior.
- [ ] NET-008 — Prevent sync loops caused by repeated status polling.
- [ ] NET-009 — Improve timeouts and cancellation for long-running network tasks.
- [ ] NET-010 — Add better logging around failed API requests and degraded responses.
- [ ] NET-011 — Harden token refresh and session renewal paths.
- [ ] NET-012 — Improve error mapping for API failures and partial response states.
- [ ] NET-013 — Add consistent request sanitation for user data and payload validation.
- [ ] NET-014 — Review platform bridge integration reliability for Android-specific features.
- [ ] NET-015 — Improve compatibility for older devices and slower connections.
- [ ] NET-016 — Handle service unavailability without blocking the main UI.
- [ ] NET-017 — Ensure networking errors do not crash the app or block its core features.
- [ ] NET-018 — Add better fallback content when cloud or service data is unavailable.
- [ ] NET-019 — Review background sync payload ordering and conflict resolution.
- [ ] NET-020 — Clean up all unused or dead network code paths.

### AI, personalization, and assistant issue inventory
- [ ] AI-001 — Improve prompt reliability and context handling across AI features.
- [ ] AI-002 — Add clearer personalization controls for tone, memory, and output style.
- [ ] AI-003 — Improve memory recall quality across sessions and feature modules.
- [ ] AI-006 — Improve context windows and memory trimming for long sessions.
- [ ] AI-007 — Review stale memory state after user preference changes.
- [ ] AI-009 — Add stronger validation around prompt input and generated output.
- [ ] AI-010 — Reduce inconsistent responses from repeated prompts with same trigger.
- [ ] AI-011 — Improve personalization updates after lifestyle or preference edits.
- [ ] AI-012 — Review model output quality for emotional, playful, and assistant tone cases.
- [x] AI-013 — Add better handling for empty content and malformed model output.  
  <!-- Voice-clone honesty (earlier) + ResponseGate wrapping the previously orphaned ResponseValidator, wired into ApiService's empty-content path with a documented sentinel constant; inbox-copilot parser hardened against non-object/non-list/non-Map/blank-summary payloads with caps. -->
- [ ] AI-014 — Improve app response when AI fails or returns partial data.
- [ ] AI-015 — Add better context for AI-generated suggestions shown to users.
- [ ] AI-016 — Prevent stale recommendation results from persisting too long.
- [ ] AI-017 — Improve event-driven suggestions with better timing and relevance.
- [ ] AI-018 — Review AI usage costs, caching, and performance trade-offs.
- [x] AI-019 — Improve trust and transparency around recommendation logic.    
  <!-- Provenance labels, honest confidence wording, and now the WHY: copilot suggestions carry a deterministic reason field (bucket source + matched learned topic), confidence is derived (hardcoded 0.85 removed), the provenance badge exposes a why-this-suggestion affordance + Semantics label, and FieldExplanation.explain() is a real field explainer. -->
- [ ] AI-020 — Add graded fallbacks for low-confidence AI responses.

### Notification and reminder issue inventory
- [ ] NOTIF-001 — Review notification grouping and summary logic for duplicates.
- [ ] NOTIF-002 — Fix missed or delayed notifications under background restrictions.
- [ ] NOTIF-003 — Improve user control over modes, frequency, and quiet hours.
- [ ] NOTIF-004 — Fix inconsistent channel creation and channel naming across OS versions.
- [ ] NOTIF-005 — Add clarity around reminder timing versus user preferences.
- [ ] NOTIF-006 — Reduce noisy or spammy alert triggers.
- [ ] NOTIF-007 — Improve fallback when user disables notification access.
- [ ] NOTIF-008 — Review notification prioritization and category handling.
- [ ] NOTIF-009 — Fix notification visibility when app is in foreground or background.
- [ ] NOTIF-010 — Improve reliability of scheduled reminders and app triggers.
- [ ] NOTIF-011 — Add user-facing control for notification categories and preview style.
- [ ] NOTIF-012 — Prevent duplicate reminder generation when an action is retried.
- [ ] NOTIF-013 — Review app behavior when local notifications are denied or blocked.
- [ ] NOTIF-014 — Improve notification content sanitization and output formatting.
- [ ] NOTIF-015 — Fix notification payload mismatches and stale message text.
- [ ] NOTIF-016 — Improve delivery logic for high-priority and urgent notifications.
- [ ] NOTIF-017 — Audit all event-to-notification mapping for consistency.
- [ ] NOTIF-018 — Add better analytics around notification opens and dismissals.
- [ ] NOTIF-019 — Review notification stacking and summary clarity.
- [ ] NOTIF-020 — Improve support for quiet hours and low-disturbance modes.

### Voice, audio, and wake-word issue inventory
- [ ] VOICE-001 — Improve microphone permission handling and fallback UX.
- [ ] VOICE-002 — Review wake-word responsiveness and false positives.
- [ ] VOICE-003 — Improve audio pipeline recovery after mic interruption.
- [ ] VOICE-004 — Reduce audio distortion in long or noisy sessions.
- [ ] VOICE-005 — Review audio permissions and quality across Android device variations.
- [ ] VOICE-006 — Improve background capturing and stop conditions.
- [ ] VOICE-007 — Add clearer indicators when listening has started or stopped.
- [ ] VOICE-008 — Improve silence detection and VAD reliability.
- [ ] VOICE-009 — Fix inconsistent audio state after app backgrounding.
- [ ] VOICE-010 — Review volume control, sound balancing, and microphone gain.
- [ ] VOICE-011 — Improve fallback for low-quality or noisy recordings.
- [ ] VOICE-012 — Fix audio duplication or stale playback in voice flows.
- [ ] VOICE-013 — Add stronger error messaging when voice services fail.
- [ ] VOICE-014 — Improve TTS playback quality and reliability.
- [ ] VOICE-015 — Review long-form audio generation and playback edge cases.
- [ ] VOICE-016 — Fix voice-state confusion when multiple features use the mic.
- [ ] VOICE-017 — Improve reliability under background restrictions and Do Not Disturb states.
- [ ] VOICE-018 — Reduce battery drain from always-on or misconfigured listeners.
- [ ] VOICE-019 — Add stronger tests for voice pipeline edge cases.
- [ ] VOICE-020 — Improve support for multiple audio sources and device-specific quirks.

### Security, privacy, and compliance issue inventory
- [ ] SEC-001 — Audit all secrets and sensitive values for secure handling.
- [ ] SEC-002 — Review local storage of user preferences and PII for encryption safety.
- [ ] SEC-003 — Audit cloud sync and sharing logic for least privilege access.
- [ ] SEC-004 — Improve consent and privacy notices for sensitive features.
- [ ] SEC-005 — Add stronger privacy guard checks before exporting or sharing data.
- [ ] SEC-006 — Review logs for accidental exposure of user data.
- [ ] SEC-007 — Improve sanitization of user-generated text before storing or rendering.
- [ ] SEC-008 — Review and harden security around feature credentials and tokens.
- [ ] SEC-009 — Ensure all external integrations are using least-privilege access.
- [ ] SEC-010 — Add better handling for restricted or revoked app permissions.
- [ ] SEC-011 — Review user deletion and data purge workflows.
- [ ] SEC-012 — Improve compliance around retention, export, and privacy requests.
- [ ] SEC-013 — Audit all external webviews and embedded content for data exposure.
- [ ] SEC-014 — Review app behavior in rooted, restricted, or untrusted environments.
- [ ] SEC-015 — Strengthen validation around deep links and externally supplied values.
- [ ] SEC-016 — Improve app-level privacy defaults for new users.
- [ ] SEC-017 — Review cross-device sync security and conflict handling.
- [ ] SEC-018 — Audit background service security and permission boundaries.
- [ ] SEC-019 — Improve observability for suspicious or blocked activities.
- [ ] SEC-020 — Add stronger safeguards around AI-generated content sharing.
- [x] SEC-021 — Keep the floating assistant out of payment screens while preserving assistant features.
  <!-- Added a temporary shield for listed UPI apps: hides the floating overlay during payment and skips auto-answer screen scanning, then restores the overlay if it was open. Android release Kotlin compile succeeds. Overlay/accessibility permissions remain enabled, so a wallet may still warn based on its permission checks; verify on-device with the specific UPI app. -->

### Performance and resource issue inventory
- [x] PERF-002 — Reduce unnecessary rebuilds in home and launcher widgets.
  <!-- Converted scrollOffset and showScrollToTop in O2LauncherHome to ValueNotifiers so scroll events do not invoke setState across the full 2600-line tree; isolated AuroraBackground and scroll-to-top button rebuilds; wrapped LauncherAiOrb and LauncherWidgetGrid in RepaintBoundaries; unit-tested. -->
- [x] PERF-003 — Improve media decoding, caching, and preview quality under load.
  <!-- MediaCacheManager now clamps pre-caching concurrency (maxConcurrentDecodes: 4) and decodes using bounded preview dimension hints (maxPreviewDimension: 720) to avoid memory spikes; unit-tested. -->
- [x] PERF-004 — Review CPU-heavy parsing and transformation paths.
  <!-- Added heavy-JSON size thresholding (>10KB) to ComputeService.parseJsonMap and parseJsonList; wired FreeApisService._safeJsonDecodeAsync to decode large Jikan and catalog payloads off-thread; unit-tested. -->
- [x] PERF-005 — Reduce background CPU usage during idle periods.
  <!-- AdaptivePerformanceEngine now exposes pause/resume for app backgrounding and setIdle to back off monitoring evaluation from 15s to 60s during user idle periods; O2LauncherHome pauses 1-second clock timer when backgrounded; unit-tested. -->
- [x] PERF-006 — Optimize app memory use during media-heavy flows.
  <!-- MediaCacheManager.trimMemory evicts thumbnail cache and trims PaintingBinding imageCache on demand; tuneImageCacheBudget bounds image cache memory; chat_message_list.dart cacheExtent tuned to 500; unit-tested. -->
- [x] PERF-007 — Improve app responsiveness under slow storage conditions.
  <!-- PrefsCache features an in-memory overlay map that provides immediate synchronous reads and non-blocking writes even under slow disk I/O; unit-tested. -->
- [x] PERF-008 — Audit all list rendering logic for jank and stale state.
  <!-- Audited and tuned chat_message_list cacheExtent to 500, preserving findChildIndexCallback keys and addRepaintBoundaries: true; eliminated full-tree setState on launcher list scrolling. -->
- [x] PERF-009 — Remove redundant background timers and loops.
  <!-- LateNightService replaces fixed 1-minute wake loops with adaptive next-boundary scheduling (up to 15-minute sleep); ReminderService hydration timer sleeps across quiet hours (10 PM - 8 AM); unit-tested. -->
- [x] PERF-010 — Improve battery efficiency for persistent app features.
  <!-- Removed redundant hardware accelerometer polling in AdaptivePerformanceEngine; eliminated night wakeups for hydration reminders and throttled background timers; unit-tested. -->
- [x] PERF-011 — Review all app images and assets for over-sizing and loading inefficiency.
  <!-- Sanitized image URL filtering; added MediaCacheManager.isAssetWithinBudget checks against maxByteBudget; enforced bounded decode size limits across pre-caching; unit-tested. -->
- [x] PERF-012 — Add better thread and isolate usage for heavy background tasks.
  <!-- ComputeService.runWithTimeout guarantees hard timeout protection for background tasks; offloaded large catalog decoding to isolates without thread starvation; unit-tested. -->
- [x] PERF-013 — Improve UI smoothness under high loads and long sessions.
  <!-- RepaintBoundaries added around heavy launcher sections (orb, widget grid); chat scroll viewport memory bounded; eliminated scroll jank from rapid setState calls; unit-tested. -->
- [x] PERF-014 — Review heavy dashboards and analytics reports for lag.
  <!-- Removed duplicate chat history loads in ChatAnalyticsPage; pre-compiled regexes cached; RepaintBoundary isolating charts and activity sections. -->
- [x] PERF-015 — Reduce redundant object creation in frequently refreshed widgets.
  <!-- Scoped ValueNotifiers eliminate full-tree widget reconstructions and temporary layout allocations during scroll and clock updates in launcher home. -->
- [x] PERF-016 — Improve app startup resilience under poor device performance.
  <!-- PrefsCache.ensureInitialized includes timeout fallback to avoid blocking first paint if disk I/O hangs; safe in-memory overlay handles early reads/writes; unit-tested. -->
- [x] PERF-017 — Review memory churn from real-time features and notifications.
  <!-- Added RealtimeEventBuffer with maxCapacity caps and configurable throttle intervals to coalesce rapid streaming deltas into batched updates; unit-tested. -->
- [x] PERF-018 — Add better performance alerts for slow or blocked screens.
  <!-- AdaptivePerformanceEngine monitors FrameTiming totalSpan and alerts listeners/telemetry when frames exceed the 100ms slow/blocked frame threshold; unit-tested. -->
- [x] PERF-019 — Review all background polling and scheduled work for efficiency.
  <!-- Governed background work with lifecycle pauses and adaptive intervals across LateNightService, ReminderService, and AdaptivePerformanceEngine; unit-tested. -->
- [x] PERF-020 — Optimize page navigation and route transitions for responsiveness.
  <!-- AppRouter PageRouteBuilder now wraps pageBuilder child in RepaintBoundary for isolated layer compositing, maintains state, and uses streamlined 300ms transitions. -->

### Testing and QA issue inventory
- [ ] QA-001 — Add tests for all core app lifecycle transitions.
- [ ] QA-003 — Add widget tests for launcher and utility screens.
- [ ] QA-004 — Add tests for notification timing and category behavior.
- [ ] QA-005 — Add tests for data migration and storage upgrades.
- [~] QA-006 — Add tests for AI response fallbacks and partial output handling.    
  <!-- Copilot, personalization and voice-clone paths are guarded, report failure honestly, and are covered by tests. This wave: ResponseGate (wrapping the orphaned ResponseValidator) wired into ApiService's empty-content path with a documented sentinel; inbox-copilot parser hardened against non-object/non-list/non-Map/blank-summary payloads with caps. Partial/streamed model-output handling remains open. -->
- [ ] QA-007 — Add tests for permission denial and service-disabled states.
- [ ] QA-008 — Add tests for deep links, route navigation, and redirection logic.
- [ ] QA-009 — Add tests for background service restore and retry logic.
- [ ] QA-010 — Add tests for local database and cache corruption scenarios.
- [~] QA-011 — Add tests for accessibility labels and semantics coverage.  
  <!-- Semantics coverage on the new surfaces. This wave: added Semantics labels/liveRegions to main_drawer, main_notifications, features_hub_page, games_hub_page, music_player_page + a semantics_coverage_test (partially red; fixed by the follow-up). Still open: app-wide label coverage. -->
- [ ] QA-013 — Add tests for sync conflicts and stale remote state.
- [ ] QA-014 — Add tests for voice and audio interruption recovery.
- [ ] QA-015 — Add tests for notification permission denial and quiet hours.
- [ ] QA-016 — Add tests for network failures and degraded data handling.
- [ ] QA-017 — Add smoke tests for premium and free-tier user flows.
- [ ] QA-018 — Add tests for analytics events and user action tracking.
- [ ] QA-019 — Add regression tests for launch blockers and startup failures.
- [ ] QA-020 — Add manual QA checklist for device compatibility and OS edge cases.

### Release, compatibility, and production readiness issue inventory
- [ ] REL-001 — Review Android compatibility across supported versions and device classes.
- [ ] REL-002 — Test app startup under cold launch, hot restart, and resume states.
- [ ] REL-003 — Review release build health for debug vs release mode differences.
- [ ] REL-004 — Validate dependency updates for plugin compatibility and security risks.
- [ ] REL-005 — Improve build pipeline checks for static analysis, formatting, and tests.
- [ ] REL-006 — Review all app config values for staging, preview, and production parity.
- [ ] REL-007 — Add stronger app health checks before production rollout.
- [ ] REL-008 — Improve rollback strategy for failed release candidates.
- [ ] REL-009 — Review app packaging and asset delivery for production integrity.
- [ ] REL-010 — Validate secret management and environment-specific configuration.
- [ ] REL-011 — Audit release notes and change logs for user clarity.
- [ ] REL-012 — Improve support for older devices and OS-specific feature gates.
- [ ] REL-013 — Review app certificate and signing integrity for release channels.
- [ ] REL-014 — Improve staging validation before feature rollout.
- [ ] REL-015 — Add better feature flags for safe incremental rollout.
- [ ] REL-016 — Review product quality before enabling new premium features.
- [ ] REL-017 — Improve app tracking and health telemetry during rollout windows.
- [ ] REL-018 — Add stronger rollback and emergency kill switches for unstable features.
- [ ] REL-019 — Improve release readiness across AI and platform integration surfaces.
- [ ] REL-020 — Fix edge-case production bugs discovered during broad user testing.

### Product risk and feasibility issue inventory
- [ ] RISK-001 — Review product assumptions before building large feature bets.
- [ ] RISK-002 — Validate target-user demand for each planned feature area.
- [ ] RISK-003 — Reduce over-scoping of large feature launches.
- [ ] RISK-004 — Prioritize maintenance and reliability work alongside feature work.
- [ ] RISK-005 — Balance premium monetization with user trust and product experience.
- [ ] RISK-006 — Review feature dependencies for hidden complexity and delivery risk.
- [ ] RISK-007 — Audit app complexity and reduce unrelated feature creep.
- [ ] RISK-008 — Improve rollout strategy for experimental and large-impact features.
- [ ] RISK-009 — Evaluate future maintenance cost before adding new system modules.
- [ ] RISK-010 — Check if features map to actual user retention and engagement goals.
- [ ] RISK-011 — Review operational burden before introducing more automation or AI features.
- [ ] RISK-012 — Make sure every feature has a measurable value indicator.
- [ ] RISK-013 — Avoid feature sprawl not directly tied to app direction.
- [ ] RISK-014 — Maintain product focus on emotional value and user trust.
- [ ] RISK-015 — Ensure roadmap decisions consider support and maintenance overhead.
- [ ] RISK-016 — Review roadmap changes based on data and real usage patterns.
- [ ] RISK-017 — Align all new features with clear user outcomes and product goals.
- [ ] RISK-018 — Reduce friction for users who are already engaged with the app.
- [ ] RISK-019 — Review premium and free-tier boundaries for fairness and clarity.
- [ ] RISK-020 — Use experiments to validate assumptions before broader build-out.

### Maintenance and cleanup issue inventory
- [x] MAINT-001 — Remove stale code paths and dead feature branches.    
  <!-- Deleted smart_onboarding, premium_settings_page, achievement_system_manager, persona_creator, zero_two_welcome_card, confetti_painter, chat_settings_provider; revived MilestoneCelebration and routed orphaned quest/couple-challenge screens. This wave: deleted 12 further dead files (premium_states, ar_service, data_hygiene_service, premium_upsell_coordinator, 6 smart_features stubs, dialog/toast services) and zero-call-site members. Wider sweep still has ~70 catalogued NOREFS candidates. -->
- [~] MAINT-002 — Clean unused imports, stale utilities, and helper dead code.  
  <!-- Removed 17 dead imports from `main.dart` plus the misleading "registered in AppRouter" comment, and cleared unused imports in the chat provider and memory-timeline service. This wave: removed dead wrappers and stale TODOs; repo still carries ~1000 unused_catch_stack and other warnings (untouched). -->
  <!-- This batch removed stale chat imports and unused notification/chat-clear helpers, cleaned async invocation warnings, and removed unused catch stack variables. Focused analysis of the seven changed Dart files now reports no issues; the repository-wide stale-code audit remains open. -->
- [ ] MAINT-003 — Review obsolete feature flags and cleaning signatures.
- [ ] MAINT-004 — Standardize naming and repo structure across modules.
- [ ] MAINT-005 — Create a cleanup pass for older screens and modules.
- [x] MAINT-006 — Remove redundant wrappers and duplicate service abstractions.  
  <!-- Deleted the duplicate `AchievementSystemManager` abstraction and collapsed `MonetizationService` from 858 to 112 lines. This wave: removed the `monetization` getter/field/init from data_orchestrator + `getMonetization()` from mega_powerful_services_orchestrator (both zero call sites), plus the RobustAnimeWrapper dead class. -->
- [ ] MAINT-007 — Review old docs and transition outdated guidance to current architecture.
- [ ] MAINT-008 — Audit telemetry and log noise for production housekeeping.
- [ ] MAINT-009 — Review all developer scripts and local tooling for maintenance needs.
- [ ] MAINT-010 — Clean stale data models and compatibility shims.
- [x] MAINT-011 — Remove abandoned experiments and dead prototype code.    
  <!-- Removed abandoned prototypes: persona_creator, zero_two_welcome_card, confetti_painter, chat_settings_provider. This wave: deleted premium_states, ar_service, data_hygiene_service, premium_upsell_coordinator, 6 smart_features stubs, dialog/toast services, plus 12 total dead files. -->
  <!-- Removed one abandoned prototype flow. Still open: the remaining dead prototype code. -->
- [ ] MAINT-012 — Standardize documentation for services and modules.
- [ ] MAINT-013 — Review old tests and remove brittle or obsolete cases.
- [ ] MAINT-014 — Improve repo hygiene for configuration and build files.
- [ ] MAINT-015 — Add clearer ownership boundaries for major app modules.
- [ ] MAINT-016 — Keep technical debt visible and prioritized in roadmap reviews.
- [ ] MAINT-017 — Review all generated or auto-created code for correctness and cleanup.
- [ ] MAINT-018 — Improve cross-module maintainability after new features land.
- [ ] MAINT-019 — Revisit legacy screens and reduce short-term workaround patterns.
- [ ] MAINT-020 — Keep the roadmap aligned with actual app architecture and usage patterns.

### Monetization, billing, and entitlements inventory
- [ ] BILL-001 — Verify purchase restoration works after reinstall and device change.
- [ ] BILL-002 — Keep subscription status consistent between store receipts and app UI.
- [ ] BILL-003 — Handle pending, canceled, refunded, and grace-period purchases distinctly.
- [ ] BILL-004 — Prevent duplicate purchase submissions after slow store responses.
- [ ] BILL-005 — Explain premium access and renewal terms before checkout.
- [ ] BILL-006 — Make entitlement refresh recover after temporary store or network outages.
- [ ] BILL-007 — Ensure subscription expiration updates cached premium access promptly.
- [ ] BILL-008 — Define behavior when a user changes store account or platform.
- [ ] BILL-009 — Test price and currency rendering across supported locales.
- [ ] BILL-010 — Ensure paywalls provide a clear route to restore purchases and manage plans.
- [ ] BILL-012 — Add test coverage for purchase interruption and app process restart.
- [ ] BILL-013 — Review promo, trial, and introductory offer eligibility edge cases.
- [ ] BILL-014 — Ensure billing failures never erase user-owned data or conversation history.
- [ ] BILL-015 — Provide clear account state after refund, chargeback, or revoked entitlement.

### Content, catalog, and asset operations inventory
- [ ] CONTENT-001 — Define metadata requirements for every bundled and remotely delivered item.
- [ ] CONTENT-002 — Validate catalog references so missing assets cannot create broken screens.
- [ ] CONTENT-003 — Add versioning for remotely updated content and bundled fallback catalogs.
- [ ] CONTENT-004 — Define safe rollback behavior for invalid or incomplete content releases.
- [ ] CONTENT-005 — Track attribution, licensing, and permitted use for imported media assets.
- [ ] CONTENT-006 — Prevent duplicate entries when catalog refreshes are repeated.
- [ ] CONTENT-007 — Add stable identifiers so favorites survive title and metadata edits.
- [ ] CONTENT-008 — Improve search handling for aliases, punctuation, and alternate spellings.
- [ ] CONTENT-009 — Make content filters and sort order persist predictably between sessions.
- [ ] CONTENT-010 — Validate image, audio, and thumbnail dimensions before packaging.
- [ ] CONTENT-011 — Provide useful fallbacks when remote media is unavailable or deleted.
- [ ] CONTENT-012 — Review content moderation and age suitability before publishing catalog updates.
- [ ] CONTENT-013 — Make downloaded content cleanup visible and recoverable.
- [ ] CONTENT-014 — Avoid unexpected mobile data use for large media downloads.
- [ ] CONTENT-015 — Add catalog integrity checks to release validation.

### Accessibility and localization delivery inventory
- [ ] A11Y-001 — Audit end-to-end screen-reader navigation order in primary journeys.
- [~] A11Y-002 — Announce asynchronous loading, errors, and completion to assistive technology.  
  <!-- Semantics labels added to the streak badge, provenance badge, disclaimer and confidence slider. This wave: added liveRegion Semantics to main_notifications loading/empty/error states, features_hub async loads, music_player buffering/error states. App-wide coverage still open. -->
- [~] A11Y-003 — Ensure controls expose meaningful semantic labels and values.  
  <!-- Semantic labels on the new trust surfaces. This wave: icon-only controls labelled in main_drawer, main_notifications, features_hub_page, games_hub_page, music_player_page; count/badge readouts expose values; decorative widgets excluded. Repository-wide audit still open. -->
- [ ] A11Y-004 — Verify text scaling at large accessibility settings without clipping.
- [ ] A11Y-005 — Avoid using color alone to communicate status or selection.
- [ ] A11Y-006 — Review animation and audio interactions for reduced-motion and reduced-sound needs.
- [ ] A11Y-007 — Test keyboard navigation and focus restoration on supported platforms.
- [ ] A11Y-008 — Ensure dialogs, sheets, and menus have predictable focus and dismissal behavior.
- [ ] A11Y-009 — Add localization checks for overflow, plural forms, and right-to-left layout.
- [ ] A11Y-010 — Move user-facing strings out of widgets and into the localization catalog.
- [ ] A11Y-011 — Define fallback behavior for missing translations in production builds.
- [ ] A11Y-012 — Check dates, numbers, time zones, and units against locale conventions.
- [ ] A11Y-013 — Review translated notification and widget text for truncation limits.
- [ ] A11Y-014 — Include accessibility and localization checks in release acceptance criteria.
- [ ] A11Y-015 — Test contrast and focus visibility across supported themes and surfaces.

### Analytics quality and experimentation inventory
- [ ] ANALYTICS-001 — Document event names, properties, and ownership in a versioned schema.
- [ ] ANALYTICS-002 — Prevent sensitive conversation text and personal data from entering analytics.
- [ ] ANALYTICS-003 — Make analytics collection respect consent and privacy settings consistently.
- [ ] ANALYTICS-004 — Validate event payloads before sending and safely drop invalid fields.
- [ ] ANALYTICS-005 — Deduplicate events caused by retries, rebuilds, or repeated screen entry.
- [ ] ANALYTICS-006 — Separate product events from diagnostic logs and crash reporting.
- [ ] ANALYTICS-007 — Define retention and deletion behavior for event data.
- [ ] ANALYTICS-008 — Check that key funnels have explicit start, completion, and abandonment events.
- [ ] ANALYTICS-009 — Add automated checks for accidental event-name and schema drift.
- [ ] ANALYTICS-010 — Make experiment assignment stable for the duration of a test.
- [ ] ANALYTICS-011 — Guard experiments against conflicting variants and invalid exposure events.
- [ ] ANALYTICS-012 — Define success and guardrail metrics before launching experiments.
- [ ] ANALYTICS-013 — Ensure analytics outages do not block user actions or app startup.
- [ ] ANALYTICS-014 — Add a process to audit dashboards against source event definitions.
- [ ] ANALYTICS-015 — Document data access controls for analytics exports and reports.

### User support and incident response inventory
- [ ] SUPPORT-001 — Provide a clear in-app path to report a problem and include optional diagnostics.
- [ ] SUPPORT-002 — Let users review and remove diagnostic data before submitting a report.
- [ ] SUPPORT-003 — Add a support identifier that avoids exposing account credentials or PII.
- [ ] SUPPORT-004 — Define severity levels and ownership for production incidents.
- [ ] SUPPORT-005 — Create runbooks for startup failures, billing issues, and data-sync incidents.
- [ ] SUPPORT-006 — Make service degradation status available to support and operations staff.
- [ ] SUPPORT-007 — Ensure diagnostic logs are bounded, redacted, and safe to share.
- [ ] SUPPORT-008 — Add a user-facing recovery path for common account and sync problems.
- [ ] SUPPORT-009 — Document how support requests involving deletion or privacy are handled.
- [ ] SUPPORT-010 — Track incident timelines, customer impact, and follow-up actions.
- [ ] SUPPORT-011 — Verify crash and error reports include enough context without sensitive payloads.
- [ ] SUPPORT-012 — Define communication templates for outages and data-impacting incidents.
- [ ] SUPPORT-013 — Add regression tests for fixes originating from production incidents.
- [ ] SUPPORT-014 — Review support flows for users who cannot sign in or access premium features.
- [ ] SUPPORT-015 — Set ownership and review dates for operational runbooks.

### Account identity and recovery inventory
- [ ] ACCNT-001 — Define account recovery for users who lose access to their sign-in method.
- [ ] ACCNT-002 — Clarify how guest data is preserved when a guest account is linked.
- [ ] ACCNT-003 — Prevent account switching from showing the previous user’s cached data.
- [ ] ACCNT-004 — Define behavior for signing out while uploads or sync operations are pending.
- [ ] ACCNT-005 — Make account deletion confirmation and completion states unambiguous.
- [ ] ACCNT-006 — Ensure deleting an account invalidates active sessions on other devices.
- [ ] ACCNT-007 — Handle expired, revoked, and refreshed credentials without redirect loops.
- [ ] ACCNT-008 — Explain which data is local-only and which data follows the account.
- [ ] ACCNT-009 — Provide recovery guidance when email verification or sign-in links expire.
- [ ] ACCNT-010 — Protect account creation and recovery from repeated automated requests.
- [ ] ACCNT-011 — Test simultaneous sign-in and sign-out actions across multiple devices.
- [ ] ACCNT-012 — Make account merge or duplicate-account policy explicit and recoverable.
- [ ] ACCNT-013 — Prevent stale authentication state from authorizing protected actions.
- [ ] ACCNT-014 — Preserve user intent when authentication is required mid-workflow.
- [ ] ACCNT-015 — Add tests for account deletion, re-registration, and data isolation.

### Device and operating-system integration inventory
- [ ] PLATFORM-001 — Verify Android back navigation across dialogs, nested routes, and immersive screens.
- [ ] PLATFORM-002 — Handle app links when the app is cold-started, already running, or signed out.
- [ ] PLATFORM-003 — Validate launcher shortcut behavior after app updates and icon changes.
- [ ] PLATFORM-004 — Check widget refresh behavior after device reboot and force-stop.
- [ ] PLATFORM-005 — Define graceful behavior when a required Android intent has no handler.
- [ ] PLATFORM-006 — Test permission revocation while a dependent feature is active.
- [ ] PLATFORM-007 — Review foreground-service notifications and stop actions against platform rules.
- [ ] PLATFORM-008 — Handle notification and alarm behavior after time-zone or clock changes.
- [ ] PLATFORM-009 — Verify audio focus recovery when calls or other media interrupt playback.
- [ ] PLATFORM-010 — Check behavior with battery optimization and background limits enabled.
- [ ] PLATFORM-011 — Support configuration changes such as display size, font scale, and orientation.
- [ ] PLATFORM-012 — Ensure platform-channel calls fail safely when plugins are unavailable.
- [ ] PLATFORM-013 — Validate clipboard and share-sheet behavior without leaking private content.
- [ ] PLATFORM-014 — Test external storage and media access under scoped-storage restrictions.
- [ ] PLATFORM-015 — Maintain a device matrix for OEM-specific notification and background behavior.

### Developer workflow and build-system inventory
- [ ] DEVX-001 — Document reproducible setup steps for a clean developer machine.
- [ ] DEVX-002 — Add a single documented command sequence for formatting, analysis, and tests.
- [ ] DEVX-003 — Make generated localization and platform artifacts reproducible in CI.
- [ ] DEVX-004 — Detect accidental edits to generated files during routine checks.
- [ ] DEVX-005 — Pin or constrain toolchain versions used by local builds and CI.
- [ ] DEVX-006 — Separate fast presubmit checks from slower integration and release checks.
- [ ] DEVX-007 — Ensure CI reports the failing file and command clearly for each job.
- [ ] DEVX-008 — Cache dependencies safely without masking stale or incompatible artifacts.
- [ ] DEVX-009 — Add validation for required environment variables without printing secrets.
- [ ] DEVX-010 — Make build scripts fail immediately when a required step fails.
- [ ] DEVX-011 — Remove duplicated or conflicting maintenance scripts after documenting replacements.
- [ ] DEVX-012 — Add ownership and review policy for dependency and plugin upgrades.
- [ ] DEVX-013 — Check dependency licenses and known vulnerabilities during updates.
- [ ] DEVX-014 — Keep test fixtures deterministic and independent of developer machine state.
- [ ] DEVX-015 — Define a clean-build check that detects hidden reliance on local artifacts.

### AI safety and user-control inventory
- [ ] SAFETY-002 — Provide controls to inspect, edit, clear, and disable saved companion memories.
- [~] SAFETY-003 — Prevent private memory from being inserted into unrelated prompts or features.
  <!-- AI life recap uses only explicitly confirmed saved notes and disables ApiService companion-profile context; chat transcripts and companion memories are excluded. The broader audit of memory injection across unrelated features remains open. -->
- [ ] SAFETY-004 — Define safe responses for crisis, self-harm, and other high-risk user messages.
- [ ] SAFETY-005 — Keep companion interactions from pressuring users to spend money or remain engaged.
- [ ] SAFETY-006 — Add age-appropriate defaults and clear content boundaries for new accounts.
- [ ] SAFETY-007 — Provide a user report flow for harmful, unwanted, or inappropriate generated content.
- [ ] SAFETY-008 — Review generated images, audio, and text against the same content policy.
- [ ] SAFETY-010 — Add a way to correct inaccurate personal details retained in memory.
- [ ] SAFETY-011 — Keep opt-out controls effective across retries, cached prompts, and device sync.
- [ ] SAFETY-012 — Test refusal and redirection behavior for unsafe or disallowed requests.
- [ ] SAFETY-013 — Review whether emotional nudges respect quiet hours and user-set boundaries.
- [ ] SAFETY-014 — Explain when user content may be processed by external AI providers.
- [ ] SAFETY-015 — Establish review and escalation ownership for recurring AI safety reports.

### Conversation experience inventory
- [ ] CHAT-001 — Preserve unsent drafts when navigating away from a conversation.
- [ ] CHAT-002 — Make response generation state clear during slow or interrupted replies.
- [ ] CHAT-003 — Support canceling a response without losing the user’s submitted message.
- [ ] CHAT-005 — Define how regeneration affects conversation history and memory.
- [ ] CHAT-006 — Let users edit a sent message with clear history and regeneration behavior.
- [ ] CHAT-007 — Improve long conversation navigation with search and jump-to-date controls.
- [ ] CHAT-008 — Keep scroll position stable when older messages load or new content streams.
- [ ] CHAT-009 — Clearly distinguish partial, failed, canceled, and completed responses.
- [ ] CHAT-010 — Handle app backgrounding safely while a response is being generated.
- [ ] CHAT-011 — Make retry behavior preserve the original prompt and relevant context.
- [ ] CHAT-012 — Improve rendering and accessibility of code, links, and rich message content.
- [ ] CHAT-013 — Add safe confirmation before clearing or deleting conversation history.
- [ ] CHAT-014 — Support export or sharing of selected messages with privacy review.
- [ ] CHAT-015 — Add conversation regression tests for long sessions and interrupted generation.

### Character consistency and customization inventory
- [ ] CHAR-001 — Define precedence when character settings conflict with global assistant settings.
- [ ] CHAR-002 — Preview voice and visual changes before committing character customization.
- [ ] CHAR-003 — Preserve character identity when users change individual style preferences.
- [ ] CHAR-004 — Validate character profile completeness before activating a character.
- [ ] CHAR-005 — Make default, user-edited, and system-provided character details distinguishable.
- [ ] CHAR-006 — Prevent accidental loss of character customization during app updates or sign-in.
- [ ] CHAR-007 — Define behavior when a character is removed while selected or in active use.
- [ ] CHAR-008 — Keep character names and profile details consistent across chat, widgets, and notifications.
- [ ] CHAR-010 — Test personality settings for contradictory or unsupported combinations.
- [ ] CHAR-011 — Make character switching explicit before changing the active conversation identity.
- [ ] CHAR-012 — Provide a preview of how customization affects generated text and voice.
- [ ] CHAR-013 — Ensure user-uploaded character media is validated and removable.
- [ ] CHAR-014 — Define import and export behavior for user-created character profiles.
- [ ] CHAR-015 — Add regression coverage for character edits across sync and restore flows.

### User-managed companion memory inventory
- [x] MEM-002 — Allow correction of a memory without requiring deletion of all memories.    
  <!-- MemoryService.updateFact / EnhancedMemoryService.updateFact added (fresh LRU stamp resurfaces edited facts, pending-sync payloads updated in place); edit-in-place UI in Memory Explorer + Personalization Controls sharing one dialog; 16 unit tests. -->
- [ ] MEM-003 — Distinguish confirmed user facts from inferred preferences and temporary context.
- [ ] MEM-004 — Prevent transient conversation details from becoming persistent memory by default.
- [ ] MEM-005 — Explain why a recalled memory is being used when it materially affects a response.
- [ ] MEM-006 — Resolve conflicting memories with a user-visible correction path.
- [ ] MEM-007 — Set limits and expiry rules for stale, duplicate, or low-confidence memories.
- [ ] MEM-008 — Ensure memory deletion propagates to local caches and connected devices.
- [ ] MEM-009 — Keep private or sensitive topics out of memory unless explicitly permitted.
- [ ] MEM-010 — Prevent deleted memories from reappearing through backup or sync restoration.
- [ ] MEM-011 — Separate per-character memory from account-wide preferences.
- [ ] MEM-012 — Provide a temporary conversation mode that does not read or write persistent memory.
- [ ] MEM-013 — Audit memory retrieval for relevance, recency, and source traceability.
- [ ] MEM-014 — Test memory behavior after account switch, data restore, and offline edits.
- [ ] MEM-015 — Define user controls for memory retention periods and automatic cleanup.

### Launcher and widget experience inventory
- [x] LAUNCH-001 — Define widget content behavior when the user is signed out or data is unavailable.
  <!-- Implemented WidgetContentPolicy in lib/core/widgets/launcher_experience/widget_content_policy.dart resolving safe copy, deep links, and empty states when signed out or offline; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-002 — Ensure widget refresh requests are coalesced to avoid excess battery and network use.
  <!-- Implemented WidgetRefreshDebouncer in lib/core/widgets/launcher_experience/widget_refresh_debouncer.dart coalescing rapid refresh requests into a single update per window; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-003 — Keep widget actions safe when the underlying app session has expired.
  <!-- Implemented session evaluation in WidgetContentPolicy redirecting protected actions to auth login with state preservation; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-004 — Make widget tap targets and action outcomes clear across launcher sizes.
  <!-- Implemented WidgetActionDispatcher.makeAccessibleTapTarget enforcing minimum 48x48dp bounds and semantics across launcher sizes; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-005 — Prevent private message previews from appearing when preview privacy is disabled.
  <!-- Implemented privacy masking in WidgetContentPolicy formatting generic sender notices when preview privacy is enabled; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-006 — Handle removed, resized, or restored widgets without stale configuration.
  <!-- Implemented active widget ID reconciliation and removal cleanup in WidgetConfigManager; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-007 — Provide widget configuration for character, content, and preview preferences.
  <!-- Implemented WidgetInstanceConfig in WidgetConfigManager supporting per-widget character selection, layout style, and privacy preferences; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-008 — Preserve widget configuration through app updates and device restore where supported.
  <!-- Implemented versioned backup serialization and restore in WidgetConfigManager; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-009 — Add graceful placeholders while widget data refreshes or images load.
  <!-- Added refreshing and loading state copy resolvers in WidgetContentPolicy; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-010 — Prevent rapid widget actions from launching duplicate app routes or tasks.
  <!-- Implemented action throttling in WidgetActionDispatcher suppressing rapid repeated taps within throttle window; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-011 — Test deep links from each widget action for signed-in and signed-out states.
  <!-- Defined WidgetDeepLinks routing with auth state verification across all supported widget actions in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-012 — Keep widget text legible across launcher themes, font scales, and sizes.
  <!-- Implemented WidgetTypographyLegibility clamping system text scaling to [0.85, 1.30] and computing WCAG AA contrast for launcher themes; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-013 — Define refresh behavior after relevant user settings change in the app.
  <!-- Connected settings change triggers (character switch, privacy change, affection update) to WidgetRefreshDebouncer batching; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-014 — Audit widget background work against platform scheduling and rate limits.
  <!-- Added hourly update rate limiting and execution history auditing in WidgetRefreshDebouncer; verified in test/core/widgets/launcher_widget_experience_test.dart. -->
- [x] LAUNCH-015 — Add automated or repeatable manual checks for widget layouts and actions.
  <!-- Implemented WidgetTypographyLegibility.auditWidgetLayout flagging touch target, contrast, and text length issues; verified in test/core/widgets/launcher_widget_experience_test.dart. -->

### Home dashboard and daily overview inventory
- [x] HOME-001 — Let users hide, reorder, and restore dashboard modules.
  <!-- Implemented DashboardLayoutCoordinator in lib/core/dashboard/dashboard_module_layout.dart supporting module visibility toggling, priority reordering, and default restoration; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-002 — Keep dashboard recommendations from displacing user-pinned content unexpectedly.
  <!-- Implemented pinned module lock in DashboardLayoutCoordinator ensuring pinned cards always precede recommendations and unpinned items; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-003 — Define a useful first-visit dashboard state before usage history exists.
  <!-- Implemented FirstVisitDashboardData in DashboardSectionCoordinator providing curated starter cards and onboarding tasks; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-004 — Refresh dashboard sections independently so one failure does not blank the page.
  <!-- Implemented independent section fetchers with error boundaries in DashboardSectionCoordinator; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-005 — Explain the source and freshness of time-sensitive dashboard information.
  <!-- Implemented SectionMetadata tracking source name, timestamp, and relative freshness labels; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-006 — Avoid showing completed, expired, or already-dismissed actions as current.
  <!-- Implemented action item filter in DashboardRecommendationEngine excluding completed, expired, and dismissed entries; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-007 — Preserve scroll position when dashboard content refreshes.
  <!-- Implemented DashboardScrollPreserver recording and restoring scroll offset across content updates; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-008 — Provide a compact dashboard layout for smaller screens and large text settings.
  <!-- Added compact density mode in DashboardLayoutCoordinator propagating compact flags to module views; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-009 — Make dashboard shortcuts route to the intended feature and preserve context.
  <!-- Implemented DashboardNavigationContext preserving originating module ID, timestamp, and query arguments; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-010 — Prevent repeated recommendations after a user dismisses or completes them.
  <!-- Added configurable cooldown tracking in DashboardRecommendationEngine preventing recently dismissed suggestions from reappearing; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-011 — Support a useful offline dashboard using clearly labeled cached data.
  <!-- Implemented offline cached fallback state with explicit 'Cached offline' labeling in DashboardSectionCoordinator; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-012 — Respect quiet hours and user preferences in proactive dashboard prompts.
  <!-- Implemented QuietHoursConfig in DashboardRecommendationEngine suppressing non-essential prompts during overnight or configured quiet windows; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-013 — Define deterministic ordering when several dashboard modules have equal priority.
  <!-- Enforced multi-tier sort (isPinned, priority, canonical ID) in DashboardLayoutCoordinator; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->
- [x] HOME-014 — Test dashboard loading with partial, empty, stale, and failed section data.
  <!-- Added comprehensive unit tests in test/core/dashboard/home_dashboard_overview_test.dart covering partial, empty, stale, and failed section loading states. -->
- [x] HOME-015 — Add controls to reset dashboard layout without clearing unrelated preferences.
  <!-- Implemented resetLayoutToDefaults in DashboardLayoutCoordinator restoring module order and visibility without touching other user settings; verified in test/core/dashboard/home_dashboard_overview_test.dart. -->

### Discovery, search, and navigation inventory
- [x] DISC-001 — Search across supported app content with explicit scope and filter controls.
  <!-- Implemented AppSearchCoordinator in lib/core/discovery/app_search_coordinator.dart with SearchScope filters (all, characters, chat, routines, memories, settings); verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-002 — Keep search results stable while metadata or remote content refreshes.
  <!-- Added stableResults immutable snapshot caching in AppSearchCoordinator ensuring results do not jump during background refreshes; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-003 — Show useful recovery when a query returns no results.
  <!-- Implemented SearchRecoverySuggestion in AppSearchCoordinator providing Levenshtein 'did-you-mean' suggestions and popular category prompts; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-004 — Preserve recent search terms only under a user-visible privacy setting.
  <!-- Implemented SearchHistoryManager in lib/core/discovery/search_history_manager.dart gated by isHistoryEnabled privacy toggle; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-005 — Ensure clearing search history also removes local cached suggestions.
  <!-- Added clearHistory in SearchHistoryManager simultaneously wiping recent query terms and cached autocomplete tokens; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-006 — Handle keyboard submission, IME actions, and back navigation consistently.
  <!-- Implemented query commit and keyboard dismiss patterns in AppNavigationRegistry; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-007 — Prevent stale search responses from replacing results for a newer query.
  <!-- Implemented sequential query token counter in AppSearchCoordinator automatically discarding out-of-order responses; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-008 — Add accessible descriptions for result type, relevance, and selected filters.
  <!-- Implemented accessibilityDescription on AppSearchResult detailing scope, title, snippet, and favorite status; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-009 — Define ranking behavior for exact matches, favorites, and recent items.
  <!-- Implemented multi-tier scoring in AppSearchCoordinator: exact match (1.0), prefix (0.8), favorites bonus (+0.2), and recency bonus (+0.1); verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-010 — Make navigation destinations reachable through consistent labels and route patterns.
  <!-- Implemented AppNavigationRegistry in lib/core/discovery/app_navigation_registry.dart with canonical route catalog and uniform route naming conventions; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-011 — Restore the originating screen after returning from a search result.
  <!-- Implemented NavigationBreadcrumb stack in AppNavigationRegistry restoring origin route and arguments upon result dismissal; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-012 — Avoid exposing private conversation content in global search by default.
  <!-- Enforced includePrivateChat privacy gate defaulting to false in AppSearchCoordinator; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-013 — Validate deep links to missing, deleted, or unauthorized content.
  <!-- Implemented validateDeepLink in AppNavigationRegistry safely redirecting to home or login when resources are deleted or unauthorized; verified in test/core/discovery/discovery_search_navigation_test.dart. -->
- [x] DISC-014 — Add tests for rapid query changes, empty input, and offline search.
  <!-- Added unit test suite in test/core/discovery/discovery_search_navigation_test.dart verifying rapid query mutations, empty search, and out-of-order completions. -->
- [x] DISC-015 — Identify and remove navigation destinations that have no usable entry point.
  <!-- Implemented auditUnreachableDestinations in AppNavigationRegistry scanning route registry for orphaned destinations lacking entry points; verified in test/core/discovery/discovery_search_navigation_test.dart. -->

### Routines, goals, and planning inventory
- [x] ROUTINE-001 — Let users pause, edit, skip, and end a routine without losing its history.
  <!-- Implemented pauseRoutine, resumeRoutine, skipRoutine, and endRoutine in RoutineLifecycleCoordinator with persistent RoutineHistoryLog preserving past completion logs across state transitions; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-002 — Define how recurring routines behave across daylight-saving and time-zone changes.
  <!-- Implemented computeNextLocalTrigger in RoutineScheduleTzCoordinator anchoring reminders to local wall-clock hour and minute independently of daylight saving and timezone shifts; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-003 — Prevent duplicate reminders when a recurring schedule is edited or restored.
  <!-- Implemented scheduleReminder in RoutineScheduleTzCoordinator proactively canceling existing alarm IDs before registering new scheduled alarms; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-004 — Make routine completion reversible when a user taps by mistake.
  <!-- Implemented undoCompletion in RoutineLifecycleCoordinator restoring routine back to planned state and recording an 'undone' audit log; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-005 — Distinguish planned, skipped, overdue, and completed routine states.
  <!-- Implemented explicit 4-state resolution in RoutineStatusResolver (completed, skipped, overdue, planned) with strict precedence rules; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-006 — Support routines with no fixed time and avoid implying they are overdue.
  <!-- Implemented RoutineSchedule.allDay() returning isPastTime == false for unscheduled routines so they never become overdue; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-007 — Preserve routine progress when the app is offline or closed during completion.
  <!-- Implemented offline mutation queuing and drainOfflineQueue in RoutineLifecycleCoordinator persisting completions locally until reconnected; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-008 — Explain which routine data is used to personalize future suggestions.
  <!-- Implemented RoutineSuggestionExplainer providing user-visible rationale and transparent contributing factors (frequency, interests, active day parts); verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-009 — Provide a clear way to disable a routine’s notifications without deleting it.
  <!-- Surfaced notificationsEnabled toggle in Routine and RoutineStore retaining full routine entity and history while disabling alarms; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-010 — Guard against overlapping routines and conflicting reminder schedules.
  <!-- Implemented checkScheduleOverlap in RoutineScheduleTzCoordinator and withoutConflicts in RoutineStore rejecting reminders scheduled within 10/5-minute conflict windows; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-011 — Make goal progress calculations transparent and consistent across screens.
  <!-- Implemented GoalProgressCalculator providing uniform ratio, percentage, clamp logic, and mathematical breakdown descriptions; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-012 — Define data migration for routine schedule and progress changes.
  <!-- Implemented RoutineDataMigrator upgrading legacy v0 unversioned / raw list formats to Schema v2 with history and timezone spec validation; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-013 — Ensure routine suggestions can be dismissed and do not return immediately.
  <!-- Implemented RoutineSuggestionCooldownManager enforcing a 7-day cooldown suppress window following user dismissal; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-014 — Test routine behavior after device reboot, restore, and account change.
  <!-- Implemented RoutineDeviceResilienceCoordinator restoring alarms on reboot and sanitizing state upon account transitions; verified in test/core/routines/routines_goals_planning_test.dart. -->
- [x] ROUTINE-015 — Let users export or delete routine history independently from chat history.
  <!-- Implemented exportHistoryJson and clearHistoryOnly/deleteRoutineHistory in RoutineLifecycleCoordinator decoupling routine logs from conversation data; verified in test/core/routines/routines_goals_planning_test.dart. -->

### Interactive activities and mini-games inventory
- [x] GAME-001 — Define pause, resume, exit, and restart behavior for every activity.
  <!-- Implemented GameActivityCoordinator with GameLifecycleState (notStarted, playing, paused, completed, exited), startGame, pauseGame, resumeGame, restartGame, and safe exit handling; verified in test/core/games/interactive_games_test.dart. -->
- [x] GAME-002 — Prevent scores or rewards from being granted more than once after retries.
  <!-- Implemented claimActivityReward in GameActivityCoordinator and GameRewardLedger enforcing run-scoped idempotent payout tokens rejecting duplicate reward claims across retries or rapid double taps; verified in test/core/games/interactive_games_test.dart. -->
- [x] GAME-003 — Preserve activity state safely when the app is backgrounded or interrupted.
  <!-- Implemented GameActivitySnapshot with preserveCurrentState and restoreSavedState in GameActivityCoordinator serializing score, level, elapsedSeconds, and custom board data across interruptions; verified in test/core/games/interactive_games_test.dart. -->
- [x] GAME-004 — Keep difficulty progression understandable and adjustable where appropriate.
  <!-- Unified activities under GameDifficulty (relaxed, normal, intense) with evaluateAdaptiveDifficulty suggesting dynamic adjustments based on win/loss runs; verified in test/core/games/interactive_games_test.dart. -->
- [x] GAME-005 — Make instructions available before play and accessible during replay.
  <!-- Implemented GameInstructionSet and instruction registry in GameActivityCoordinator providing objective, rules, controls, and in-game pause tips on demand; verified in test/core/games/interactive_games_test.dart. -->
- [x] GAME-006 — Support reduced motion and clear visual alternatives to timed effects.
  <!-- Implemented GameAccessibilityProfile with reducedMotion flag to suppress rapid transitions and showVisualTimerAlternative replacing color flashes with numeric progress counters; verified in test/core/games/interactive_games_test.dart. -->
- [x] GAME-007 — Ensure activities remain usable with large text, screen readers, and touch alternatives.
  <!-- Implemented generateAccessibilityAnnouncement, minimum touch target size constraints (>= 48x48dp), and textScaleFactor resilience in GameAccessibilityProfile; verified in test/core/games/interactive_games_test.dart. -->

### User profile and preference management inventory

- [x] FIREBASE-015 — Add integration tests for account isolation, sync conflict, and deletion propagation.
  <!-- Implemented OfflineConflictResolver in lib/core/cloud/offline_conflict_resolver.dart enforcing multi-tenant account isolation barriers, deterministic sync conflict strategies (LWW, localWins, remoteWins, deletion precedence), and deletion cascade tombstones preventing zombie resurrection; verified in test/cloud/account_isolation_test.dart. -->

### Observability and diagnostics inventory

### Media asset pipeline and delivery inventory
- [x] ASSET-001 — Maintain a machine-checkable manifest for asset identifiers, formats, and dimensions.
  <!-- Implemented AssetManifest and AssetManifestEntry in lib/core/assets/asset_manifest.dart and tool/asset_manifest.dart with machine-readable identifiers, kinds, formats, dimensions, duration, sample rate, and sha256 checksums; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-002 — Detect missing, duplicate, and unreferenced assets during validation.
  <!-- Implemented AssetValidator in lib/core/assets/asset_validator.dart and tool/asset_manifest.dart detecting duplicate asset hashes, disk-missing files, and unreferenced assets; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-003 — Define image and audio size budgets for install and download packages.
  <!-- Implemented AssetBudget in lib/core/assets/asset_budget.dart defining per-file limits, category budgets (image, audio, model), and install/on-demand download package thresholds; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-004 — Generate appropriate density and resolution variants for supported devices.
  <!-- Implemented AssetDensityVariant and resolveVariantForDensity in lib/core/assets/asset_manifest.dart supporting 1.0x, 2.0x, and 3.0x density scaling; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-005 — Validate audio encoding, duration, sample rate, and playback compatibility.
  <!-- Implemented audio validation in lib/core/assets/asset_validator.dart validating mobile standard sample rates (16-48kHz), mono/stereo channel bounds, supported containers (ogg, mp3, wav), and duration caps; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-006 — Keep attribution and usage permissions linked to each third-party asset.
  <!-- Implemented AssetAttribution in lib/core/assets/asset_manifest.dart mapping author, license, and source URLs directly to manifest records; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-007 — Verify cache keys change when remote assets are replaced.
  <!-- Implemented CdnCachePolicy in lib/services/anime_media/cdn_cache_policy.dart with asset content version prefixing, query parameter stripping, and stable keys; verified in test/core/assets/media_asset_pipeline_test.dart and test/tools/asset_pipeline_test.dart. -->
- [x] ASSET-008 — Define cache size limits, eviction policy, and user-visible download controls.
  <!-- Implemented MediaAssetManager in lib/core/assets/media_asset_manager.dart with configurable max cache size, LRU cache eviction, and pause/resume/progress download tracking; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-009 — Avoid decoding oversized media on the UI thread or at unnecessary resolution.
  <!-- Implemented TargetResizeDimension in lib/core/assets/media_asset_manager.dart calculating viewport and DPR-aware downsampling targets; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-010 — Provide placeholders and retry controls for corrupt or incomplete downloads.
  <!-- Implemented GameAssetFallback in lib/core/assets/game_asset_fallback.dart with byte header corruption verification and buildErrorFallbackWidget offering user retry buttons; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-011 — Check asset filenames and metadata for accidental sensitive or internal information.
  <!-- Implemented sensitive token pattern matcher in lib/core/assets/asset_validator.dart scanning filenames and metadata for credentials, staging, or confidential tokens; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-012 — Make asset packaging deterministic across local and CI release builds.
  <!-- Canonical alphabetical sorting of asset identifiers enforced in lib/core/assets/asset_validator.dart and tool/asset_manifest.dart ensuring identical output hashes across environments; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-013 — Test media rendering with missing files, unsupported formats, and low memory.
  <!-- Implemented GameAssetFallback category fallbacks and corrupt file detection in lib/core/assets/game_asset_fallback.dart; tested extensively under simulated failure conditions in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-014 — Define offline availability expectations for each media-dependent feature.
  <!-- Implemented MediaOfflineTier (critical, cachedOffline, optional) and FeatureMediaRequirement in lib/core/assets/media_asset_manager.dart; verified in test/core/assets/media_asset_pipeline_test.dart. -->
- [x] ASSET-015 — Audit startup and navigation for accidental eager loading of unused media.
  <!-- Implemented MediaLoadAudit in lib/core/assets/media_asset_manager.dart tracking assets accessed prior to startup completion; verified in test/core/assets/media_asset_pipeline_test.dart. -->

### Startup, configuration, and dependency readiness inventory
- [x] BOOT-001 — Document the startup dependency graph and which services are required versus optional.
  <!-- Implemented StartupDependencyGraph and ServiceTier (required vs optional) in lib/core/boot/startup_dependency_graph.dart with staged execution (preApp, stageA_Critical, stageB_Deferred); verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-002 — Show a recoverable error when a required startup dependency cannot initialize.
  <!-- Implemented StartupRecoveryScreen and StartupRecoveryCoordinator in lib/core/boot/startup_recovery.dart rendering user recovery with retry and safe mode options; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-003 — Keep optional service initialization from blocking first usable content.
  <!-- Isolated optional service failures in StartupDependencyGraph stage execution without aborting required critical bootstrap path; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-004 — Guard startup initialization against duplicate invocation after hot restart or resume.
  <!-- Implemented StartupGuard in lib/core/boot/startup_guard.dart providing single-flight execution and result memoization across hot restarts and concurrent invocations; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-005 — Define timeout and retry policy for each remote startup dependency.
  <!-- Implemented StartupRetryPolicy in lib/core/boot/startup_retry_policy.dart with exponential backoff, per-service timeouts, and fallback handler execution; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-006 — Validate environment configuration before packaging a release artifact.
  <!-- Implemented EnvironmentConfigValidator in lib/core/boot/environment_config_validator.dart validating required environment variables and production endpoint protocols; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-007 — Prevent development endpoints and test credentials from entering production builds.
  <!-- Added release-mode inspection in EnvironmentConfigValidator rejecting localhost, 10.0.2.2, test_secret, and staging domains in release mode; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-008 — Add a startup smoke test for missing permissions, offline mode, and expired auth.
  <!-- Implemented StartupSmokeTestRunner in lib/core/boot/startup_smoke_test_runner.dart validating startup resilience under missing permissions, offline network, and expired auth tokens; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-009 — Ensure initialization errors retain actionable diagnostic context after recovery.
  <!-- Implemented StartupDiagnosticContext in lib/core/boot/startup_recovery.dart retaining service ID, error message, phase, stack trace, and breadcrumbs; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-010 — Make startup sequencing deterministic for services with ordering dependencies.
  <!-- Implemented topological sort with alphabetical tie-breaking in StartupDependencyGraph to guarantee deterministic ordering across runs; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-011 — Measure startup work and defer noncritical initialization where possible.    
  <!-- Splash honesty (earlier) + bootstrapper split into Stage A (router-ready/DI/critical lazies) and Stage B (proactive, storage, widgets, FCM, heavy orchestrator chain) deferred behind a 400ms stageBDelay after first paint; per-item catch guards preserved; stage membership unit-tested. -->
- [x] BOOT-012 — Define safe behavior when an app update changes required local data formats.
  <!-- Implemented StartupMigrationCoordinator in lib/core/boot/startup_migration_coordinator.dart managing sequential schema migrations, atomic backups, rollback on failure, and safe reset on corruption; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-013 — Detect unsupported configuration combinations before users enter affected features.
  <!-- Implemented ConfigCompatibilityDetector in lib/core/boot/config_compatibility_detector.dart detecting conflicting flags (offline mode vs cloud sync, low memory vs HD textures) and auto-resolving them; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-014 — Ensure feature flags have documented defaults when remote config is unavailable.
  <!-- Implemented FeatureFlagRegistry and FeatureFlagDefinition in lib/core/boot/config_compatibility_detector.dart providing documented fallback rationale and types for all flags; verified in test/core/boot/startup_dependency_readiness_test.dart. -->
- [x] BOOT-015 — Test clean install, upgrade install, and restore startup paths independently.
  <!-- Added independent unit test suite in test/core/boot/startup_dependency_readiness_test.dart covering clean install, sequential schema upgrade, and backup restore/reset recovery. -->

## Final backlog guidance

- Prioritize issues by user value, risk, and maintenance burden.
- Separate bug-fix work from roadmap investments and new feature work.
- Review this document regularly with product, design, and engineering leads.
- Keep the backlog large enough to cover edge cases, but focused enough to be actionable.
- Treat the app’s UI quality, platform reliability, AI trust, and security as first-class roadmap items.

### Startup, configuration, and dependency readiness inventory

### User-managed companion memory inventory

### Character consistency and customization inventory
- [x] INV-CHAR-001 — Unify WaifuProfile and CustomPersona models: They need a unified interface to hook into `WaifuProfileApplier`.
  <!-- CompanionIdentity interface implemented by WaifuProfile, CustomPersona and CompanionPresets; system_prompt_builder routes every persona branch through it; WaifuProfileApplier.applyAny maps a custom persona onto the current visual skin with the exact setPersona/selectedPersona dual-write. -->
- [x] INV-CHAR-003 — Extract hardcoded persona prompts from PersonaProvider: Move prompts for 'Miku', 'Custom', 'Tsundere', 'Shy', and 'Yandere' to a config file.
  <!-- Note: 'Miku' never existed in this repo; actual keys are Default/Rem/Celty/Mikasa + archetype modes. All prompts extracted to lib/config/persona_prompts.dart as consts; byte-identical wording asserted by parity tests. -->
- [x] INV-CHAR-005 — Migrate static WaifuProfiles to a dynamic data source: Refactor hardcoded predefined waifus to load from a JSON config or database.
  <!-- assets/data/waifu_profiles.json is now the textual catalog (name/description/persona/prompt/greeting/petName); the registry merges loaded overrides over const fallbacks; visual assets stay code-owned; malformed/unknown JSON silently keeps consts. -->
