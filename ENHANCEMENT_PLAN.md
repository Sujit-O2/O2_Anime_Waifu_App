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
- [~] P2 — Increase retention with daily engagement loops, streaks, and meaningful progress rewards.  
  <!-- Streak spine consolidated (one canonical `StreakService`, colliding keys migrated, gap-reset fixed), daily goals now real and persisted, rewards moved onto the real balance. Still open: OS-scheduled reminders and the win-back push. -->
- [~] P3 — Add stronger personalization for companion behavior, responses, and voice tone.  
  <!-- The selected AI personality mode now actually reaches the system prompt (it was written and never read), plus a transparency screen. Still open: voice-tone tuning and per-signal depth. -->
- [ ] P4 — Improve premium upsell flow without interrupting core app usage.  
- [~] P7 — Create stronger habit-building loops for daily routine, wellness, and companionship features.  
  <!-- Daily goals are real, interactive and persisted with once-per-day rewards. Still open: the habit/wellness loops themselves. -->
- [ ] P9 — Improve retention with personalized check-ins and proactive reminders.
- [ ] P10 — Strengthen social and relationship loops between user and companion.
- [ ] P11 — Add richer emotional event scenes tied to real user activity.
- [ ] P14 — Add better guidance and education for first-time premium or advanced mode users.
- [ ] P15 — Expand in-app storytelling and narrative moments for deeper engagement.

### Priority 2 — Medium impact / next wave
- [ ] P16 — Expand social, memory, and relationship features across sessions.
- [ ] P17 — Add richer content and lifestyle features for home-screen engagement.
- [ ] P18 — Improve app discoverability through launcher widgets, quick actions, and shortcuts.
- [~] P19 — Add more personalized suggestions for wellness, routines, and daily tasks.  
  <!-- Daily goals are derived from the lifestyle goals chosen at onboarding. Still open: broader wellness and routine suggestions. -->
- [ ] P20 — Introduce seasonal events, themed experiences, and limited-time activities.
- [ ] P21 — Add more lifestyle themes and companion identity customization.
- [ ] P22 — Improve multi-session continuity for memories, emotional states, and evolving preferences.
- [ ] P23 — Add dynamic recommendation feeds based on time, mood, behavior, and schedule.
- [ ] P24 — Create deeper companion-specific personality arcs and evolving character moments.
- [ ] P25 — Add group or family interaction flows for shared app experience.
- [ ] P26 — Improve scheduling and planning features for daily life management.
- [ ] P27 — Expand themed collection systems for unlockables, cosmetics, and progression.
- [ ] P28 — Add user-managed content curation and favorites across app features.
- [ ] P29 — Add richer swipe, tap, and gesture actions for content browsing and interactions.
- [~] P30 — Improve personalization around lifestyle choice, interests, and AI preferences.  
  <!-- Lifestyle goals and response tone are collected at onboarding and feed daily goals. Still open: interests and AI-preference tuning. -->
- [~] P31 — Add more rich digital companion rituals and daily interactive moments.  
  <!-- The daily ritual no longer fabricates its streak, sleep and goals — it reads real state or says "Not tracked yet". Still open: new ritual moments. -->
- [ ] P32 — Improve conversion from exploration to engagement with better recommendation funnels.
- [ ] P34 — Build seasonal emotional campaigns and recurring feature events.
- [ ] P35 — Make app interactions feel more alive through behavior variation and context awareness.

### Priority 3 — Strategic / future roadmap
- [ ] P36 — Add deeper cross-device sync and backup experiences.
- [ ] P37 — Expand AI assistant capabilities with richer context and memory recall.
- [ ] P38 — Explore monetization strategies that stay aligned with the app’s emotional experience.
- [ ] P39 — Build more advanced analytics to understand feature adoption and user value.
- [ ] P40 — Evaluate accessibility and localization improvements for larger global reach.
- [ ] P41 — Add more advanced community and social sharing experiences.
- [ ] P42 — Improve content moderation and safety around AI-generated interactions.
- [ ] P43 — Expand support for advanced user personas and lifestyle modes.
- [ ] P44 — Add companion-driven productivity and planning experiences.
- [ ] P45 — Improve retention models based on usage patterns and lifecycle phases.
- [ ] P46 — Expand story and world-building features around companion identity.
- [ ] P47 — Build broader marketplace and customization opportunities.
- [ ] P48 — Improve resilience for edge-case user profiles and unusual app states.
- [ ] P49 — Launch advanced campaign and feature experimentation workflows.
- [ ] P50 — Increase app adaptability for different user archetypes and personas.
- [ ] P51 — Add more robust lifecycle event tracking and feature experimentation.
- [ ] P52 — Improve onboard and offboard UX for premium and free-tier transitions.
- [ ] P53 — Expand broader multi-language support for global reach.
- [ ] P54 — Improve feature-level analytics for content engagement and conversion.
- [ ] P55 — Build a stronger content editorial layer around app highlights and feature narrative.

## Code enhancement backlog

### Architecture & maintainability
- [ ] C2 — Standardize state management patterns across the app to make updates safer and easier to test.
- [~] C3 — Remove legacy patterns and duplicate logic across screens and widgets.    
  <!-- Colliding legacy streak keys migrated, dead onboarding flow deleted, duplicate achievement service removed. Wider duplicate-screen sweep still open. -->
  <!-- Colliding legacy streak keys migrated to `_v2` with a one-shot fold; dead `smart_onboarding.dart` deleted. Still open: the wider duplicate-screen sweep. -->
- [ ] C5 — Add clearer module ownership for services, models, and UI layers.
- [ ] C6 — Refactor large screens into focused, maintainable modules.
- [ ] C7 — Consolidate repeated utility patterns and shared helpers.
- [ ] C8 — Improve separation of app state from UI rendering logic.
- [ ] C9 — Create clearer boundaries between core logic, platform integrations, and UI shell.
- [ ] C10 — Reduce “god object” patterns inside central services and controllers.
- [ ] C11 — Improve code readability and consistency across feature modules.
- [ ] C12 — Add more structured naming conventions for domain-specific services and providers.
- [ ] C13 — Standardize event-driven patterns for feature lifecycle updates.
- [ ] C15 — Reduce duplicate platform integration code and centralize wrappers.

### Quality & stability
- [ ] C17 — Improve error handling and fallback UX for failed network, storage, or AI operations.
- [ ] C18 — Harden background services and task scheduling against retries, crashes, and stale state.
- [ ] C19 — Audit permission, privacy, and security flows for long-term robustness.
- [ ] C20 — Improve app startup resilience and graceful degradation for missing dependencies.
- [ ] C21 — Add stronger regression tests for recently repaired core modules.
- [ ] C22 — Improve failure recovery flows and offline resilience when services fail.
- [ ] C23 — Simplify and document critical app boot and dependency initialization paths.
- [ ] C24 — Improve error reporting and debugging for production crash scenarios.
- [ ] C25 — Review and harden local storage and migration logic in edge cases.
- [ ] C26 — Add better validation for malformed user data and external API payloads.
- [ ] C27 — Improve stability of background jobs and delayed actions.
- [ ] C28 — Add stronger reliability checks around notifications and alarms.
- [ ] C29 — Review app state recovery after process kill, interruption, or restore.
- [ ] C30 — Strengthen test coverage for AI features and user personalization logic.
- [ ] C31 — Audit asynchronous code paths for race conditions and stale callbacks.
- [ ] C32 — Improve observability around app startup, lifecycle, and data flow.

### Performance & UX
- [ ] C33 — Profile and reduce unnecessary rebuilds in launcher widgets and heavy screens.
- [ ] C34 — Optimize data loading, caching, and offline access across app modules.
- [ ] C35 — Improve animations, transitions, and micro-interactions for a premium feel.
- [ ] C36 — Reduce battery and memory overhead in background and UI-driven features.
- [ ] C37 — Improve responsiveness on low-end devices and older Android setups.
- [ ] C38 — Reduce repeated network and parsing overhead in app flows.
- [ ] C39 — Improve scroll performance in long lists and feed-based screens.
- [ ] C40 — Optimize image processing, memory usage, and media previews.
- [ ] C41 — Review widget tree complexity and flatten heavy layouts where possible.
- [ ] C42 — Improve startup and navigation smoothness across feature transitions.
- [ ] C43 — Optimize local caching for frequently accessed app content.
- [ ] C44 — Add better resource cleanup for timers, subscriptions, and media streams.
- [ ] C45 — Improve perceived responsiveness on user-triggered actions.
- [ ] C46 — Review the launcher and home-screen widget performance budget.
- [ ] C47 — Improve animation smoothness and haptic feedback timing.
- [ ] C48 — Optimize app behavior under memory pressure and background restrictions.

### AI, media, and feature systems
- [ ] C49 — Improve AI personalization pipeline quality and contextual memory retention.
- [ ] C50 — Strengthen notification logic, grouping, and user control around interruptions.
- [ ] C51 — Improve media ingestion, caching, and offline access for images, audio, and content lists.
- [ ] C52 — Review and optimize voice, wake-word, and conversation service performance.
- [ ] C53 — Add more reliable observability and logs for debugging feature behavior in production.
- [ ] C54 — Improve AI model output reliability and consistency across user sessions.
- [ ] C55 — Add stronger safeguards for content generation and prompt reliability.
- [ ] C56 — Improve audio pipeline quality and fallback behavior across devices.
- [ ] C57 — Better coordinate AI state with timely user feedback and interface updates.
- [ ] C58 — Improve memory timeline and context recall across app sessions.
- [ ] C59 — Review media asset delivery and local caching for cost and performance.
- [ ] C60 — Improve cross-feature integration between AI services and app state.
- [ ] C61 — Add user controls to tune AI behavior and companion output style.
- [ ] C62 — Improve service reliability when AI features are disabled or partially available.
- [ ] C63 — Expand support for different content types, media sources, and app surfaces.
- [ ] C64 — Improve integration of notifications, reminders, and app activity signals.

### Security, privacy, and platform readiness
- [ ] C65 — Audit secret handling and secure storage flows for app features.
- [ ] C66 — Improve privacy guard coverage around user data and cloud sync.
- [ ] C67 — Review app permissions and user-facing consent messaging.
- [ ] C68 — Improve secure defaults for storage, sync, and local caches.
- [ ] C69 — Add better policy checks for user-generated data and AI processing.
- [ ] C70 — Harden platform-specific integrations for Android compatibility and reliability.
- [ ] C71 — Improve compliance and transparency around data usage, retention, and deletion.
- [ ] C72 — Review notification and wake-word permissions for edge cases and clarity.
- [ ] C73 — Strengthen platform compatibility for Android versions and device classes.
- [ ] C74 — Add user-facing controls for privacy-sensitive features.
- [ ] C75 — Improve app behavior in low-trust or restricted environments.

### Ecosystem and product growth
- [ ] C76 — Add partnerships and plugin-like integrations for app experiences.
- [ ] C77 — Add more configurable feature packs and user-selected modes.
- [ ] C78 — Review content packaging and onboarding for varied user segments.
- [ ] C79 — Improve bot/companion personality depth and interaction quality.
- [ ] C80 — Add more dynamic in-app event content for loyalty and retention.
- [ ] C81 — Create a modular feature path for more advanced premium expansion.
- [ ] C82 — Review discoverability and cross-linking among app modules and features.
- [ ] C83 — Add more user-defined content buckets and curated experiences.
- [ ] C84 — Expand personalization options with more lifestyle and preference tuning.
- [ ] C85 — Improve win-back, re-engagement, and inactive-user recovery flows.
- [ ] C86 — Improve premium feature-value communication across the app.
- [ ] C87 — Add more structured feature rollout and backend experimentation mechanisms.
- [ ] C88 — Improve external app integration and deep links for smoother discoverability.
- [ ] C89 — Improve summarization and value extraction from usage data.
- [ ] C90 — Add more reliable data hygiene and cleanup workflows.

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
- [ ] F28 — Expand quality-of-life interactions for everyday routines and reminders.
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
- [ ] F47 — Add more configurable automation around daily routines and reminders.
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
- [ ] P56 — Add deeper companion mood and relationship progression arcs.
- [ ] P57 — Add richer long-term memory summaries and reflective moments.
- [ ] P58 — Add AI-generated user life recaps with positive emotional framing.
- [ ] P59 — Add custom user journeys for daily rituals, wellness, and leisure.
- [ ] P60 — Improve personalization for entertainment and content recommendations.
- [ ] P61 — Add deeper interaction loops for voice-based companions and assistant usage.
- [ ] P62 — Add more meaningful trigger-based celebrations for user milestones.
- [ ] P63 — Create deeper reward structures for learning, consistency, and growth.
- [ ] P64 — Improve emotional intelligence in companion responses and prompts.
- [ ] P65 — Add more life simulation depth around routines, events, and calendars.
- [ ] P66 — Add choices that influence progression and relationship arcs over time.
- [ ] P67 — Create personalized summaries after engagement streaks and weekly growth.
- [ ] P68 — Improve contextual reminders around tasks, habits, and emotional check-ins.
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
- [ ] C91 — Add a stricter architecture review for each major feature package.
- [ ] C92 — Improve feature isolation so each module can evolve independently.
- [ ] C93 — Add consistent API boundaries for services and providers.
- [ ] C94 — Improve migration safety and rollback support for app updates.
- [ ] C95 — Add more developer tooling for profiling, tracing, and observability.
- [ ] C96 — Improve reliability around dynamic configuration and feature flags.
- [ ] C97 — Add more robust coverage for edge case inputs and malformed data.
- [ ] C98 — Review and modernize platform-specific wrappers and shims.
- [ ] C99 — Add stronger UI debugging tools and runtime diagnostics.
- [ ] C100 — Improve test reliability and reduce flaky or slow tests.
- [ ] C101 — Add stronger contract tests for service boundaries and integrations.
- [ ] C102 — Improve code generation and templates for new modules and screens.
- [ ] C103 — Review all heavy widgets for optimization opportunities.
- [ ] C104 — Add more structured analytics for UI performance and app health.
- [ ] C105 — Improve integration stability around notifications, app lifecycle, and background tasks.
- [ ] C106 — Optimize local persistent state access and reduce unnecessary writes.
- [ ] C107 — Add stronger safeguards for memory cleanup across long-lived screens.
- [ ] C108 — Improve support for device compliance and state restoration scenarios.
- [ ] C109 — Improve code quality in older modules that were added under time pressure.
- [ ] C110 — Add a feature-level dependency map to reduce hidden cross-coupling.
- [ ] C111 — Increase observability around user flows and app feature health.
- [ ] C112 — Review all scheduler and timer logic for edge-case correctness.
- [ ] C113 — Add more resilient fallback paths for storage and sync failures.
- [ ] C114 — Improve the quality and consistency of app-level logging.
- [ ] C115 — Review analytics and event hygiene to reduce noise and confusion.
- [ ] C116 — Improve plugin upgrade safety and compatibility checks.
- [ ] C117 — Add more graceful degradation when optional features are unavailable.
- [ ] C118 — Improve release readiness checks and validation for app updates.
- [ ] C119 — Add stronger support for feature toggling and safe rollout management.
- [ ] C120 — Improve developer experience with better app diagnostics and logs.
- [ ] C121 — Review code duplication in UI and service layers.
- [ ] C122 — Improve maintainability of scheduler and background service logic.
- [ ] C123 — Add better benchmarking and monitoring for slow screens.
- [ ] C124 — Audit and clean up stale feature flags and dead code paths.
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
  <!-- Daily ritual and voice-clone replace invented data with honest empty/notice states. Empty states across all feature screens still open. -->
  <!-- Daily ritual replaces invented stats with honest empty states. Still open: empty states across all feature screens. -->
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
  <!-- Cleared the six empty-`onTap` settings controls, the dead "Clear chat"/"Clear cache" snackbars, and 7 permanently-zero record counters. The remaining `TODO(i18n)` placeholders and stray debug UI are still open. -->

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
- [~] AI-013 — Add better handling for empty content and malformed model output.  
  <!-- A simulated voice-clone backend can no longer report success or satisfy `isProfileReady`, and malformed profile ids are migrated on load. General empty-content and malformed-model-output handling is still open. -->
- [ ] AI-014 — Improve app response when AI fails or returns partial data.
- [ ] AI-015 — Add better context for AI-generated suggestions shown to users.
- [ ] AI-016 — Prevent stale recommendation results from persisting too long.
- [ ] AI-017 — Improve event-driven suggestions with better timing and relevance.
- [ ] AI-018 — Review AI usage costs, caching, and performance trade-offs.
- [~] AI-019 — Improve trust and transparency around recommendation logic.    
  <!-- Provenance labels and honest confidence wording. Explaining *why* a recommendation was made is still open. -->
  <!-- Provenance labels and honest confidence wording. Still open: explaining *why* a recommendation was made. -->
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

### Performance and resource issue inventory
- [ ] PERF-002 — Reduce unnecessary rebuilds in home and launcher widgets.
- [ ] PERF-003 — Improve media decoding, caching, and preview quality under load.
- [ ] PERF-004 — Review CPU-heavy parsing and transformation paths.
- [ ] PERF-005 — Reduce background CPU usage during idle periods.
- [ ] PERF-006 — Optimize app memory use during media-heavy flows.
- [ ] PERF-007 — Improve app responsiveness under slow storage conditions.
- [ ] PERF-008 — Audit all list rendering logic for jank and stale state.
- [ ] PERF-009 — Remove redundant background timers and loops.
- [ ] PERF-010 — Improve battery efficiency for persistent app features.
- [ ] PERF-011 — Review all app images and assets for over-sizing and loading inefficiency.
- [ ] PERF-012 — Add better thread and isolate usage for heavy background tasks.
- [ ] PERF-013 — Improve UI smoothness under high loads and long sessions.
- [ ] PERF-014 — Review heavy dashboards and analytics reports for lag.
- [ ] PERF-015 — Reduce redundant object creation in frequently refreshed widgets.
- [ ] PERF-016 — Improve app startup resilience under poor device performance.
- [ ] PERF-017 — Review memory churn from real-time features and notifications.
- [ ] PERF-018 — Add better performance alerts for slow or blocked screens.
- [ ] PERF-019 — Review all background polling and scheduled work for efficiency.
- [ ] PERF-020 — Optimize page navigation and route transitions for responsiveness.

### Testing and QA issue inventory
- [ ] QA-001 — Add tests for all core app lifecycle transitions.
- [ ] QA-003 — Add widget tests for launcher and utility screens.
- [ ] QA-004 — Add tests for notification timing and category behavior.
- [ ] QA-005 — Add tests for data migration and storage upgrades.
- [~] QA-006 — Add tests for AI response fallbacks and partial output handling.    
  <!-- Copilot, personalization and voice-clone paths are guarded, report failure honestly, and are covered by tests. Partial/streamed model-output handling is still open. -->
  <!-- Copilot and personalization paths are guarded and report failure honestly. Still open: partial-output handling broadly. -->
- [ ] QA-007 — Add tests for permission denial and service-disabled states.
- [ ] QA-008 — Add tests for deep links, route navigation, and redirection logic.
- [ ] QA-009 — Add tests for background service restore and retry logic.
- [ ] QA-010 — Add tests for local database and cache corruption scenarios.
- [~] QA-011 — Add tests for accessibility labels and semantics coverage.  
  <!-- Semantics coverage on the new surfaces. Still open: app-wide accessibility label coverage. -->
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
- [~] MAINT-001 — Remove stale code paths and dead feature branches.    
  <!-- Deleted `smart_onboarding.dart`, `premium_settings_page.dart`, `achievement_system_manager.dart`, `persona_creator.dart`, `zero_two_welcome_card.dart`, `confetti_painter.dart`, `chat_settings_provider.dart`. Revived `MilestoneCelebration` and routed the orphaned quest/couple-challenge screens. The wider stale-path sweep is still open. -->
  <!-- Deleted dead `smart_onboarding.dart`; revived `MilestoneCelebration` instead of leaving it orphaned; orphaned quest/couple-challenge screens are now routed. Still open: the full stale-path sweep. -->
- [~] MAINT-002 — Clean unused imports, stale utilities, and helper dead code.  
  <!-- Removed 17 dead imports from `main.dart` plus the misleading "registered in AppRouter" comment, and cleared unused imports in the chat provider and memory-timeline service. The repo still carries ~1000 `unused_catch_stack` and other warnings. -->
- [ ] MAINT-003 — Review obsolete feature flags and cleaning signatures.
- [ ] MAINT-004 — Standardize naming and repo structure across modules.
- [ ] MAINT-005 — Create a cleanup pass for older screens and modules.
- [~] MAINT-006 — Remove redundant wrappers and duplicate service abstractions.  
  <!-- Deleted the duplicate `AchievementSystemManager` abstraction and collapsed `MonetizationService` from 858 to 112 lines. The 16 remaining zero-call-site facade getters and other wrapper cleanup are still open. -->
- [ ] MAINT-007 — Review old docs and transition outdated guidance to current architecture.
- [ ] MAINT-008 — Audit telemetry and log noise for production housekeeping.
- [ ] MAINT-009 — Review all developer scripts and local tooling for maintenance needs.
- [ ] MAINT-010 — Clean stale data models and compatibility shims.
- [~] MAINT-011 — Remove abandoned experiments and dead prototype code.    
  <!-- Removed abandoned prototypes: `persona_creator.dart`, `zero_two_welcome_card.dart`, `confetti_painter.dart`, `chat_settings_provider.dart`. The remaining dead prototype code is still open. -->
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
  <!-- Semantics labels added to the streak badge, provenance badge, disclaimer and confidence slider. Still open: app-wide announcement coverage. -->
- [~] A11Y-003 — Ensure controls expose meaningful semantic labels and values.  
  <!-- Semantic labels on the new trust surfaces. Still open: repository-wide label audit. -->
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
- [ ] SAFETY-003 — Prevent private memory from being inserted into unrelated prompts or features.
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
- [~] MEM-002 — Allow correction of a memory without requiring deletion of all memories.    
  <!-- Per-fact delete exists; correcting a memory in place without deleting is still open. -->
  <!-- Per-fact delete exists; correcting a memory in place without deleting is still open. -->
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
- [ ] LAUNCH-001 — Define widget content behavior when the user is signed out or data is unavailable.
- [ ] LAUNCH-002 — Ensure widget refresh requests are coalesced to avoid excess battery and network use.
- [ ] LAUNCH-003 — Keep widget actions safe when the underlying app session has expired.
- [ ] LAUNCH-004 — Make widget tap targets and action outcomes clear across launcher sizes.
- [ ] LAUNCH-005 — Prevent private message previews from appearing when preview privacy is disabled.
- [ ] LAUNCH-006 — Handle removed, resized, or restored widgets without stale configuration.
- [ ] LAUNCH-007 — Provide widget configuration for character, content, and preview preferences.
- [ ] LAUNCH-008 — Preserve widget configuration through app updates and device restore where supported.
- [ ] LAUNCH-009 — Add graceful placeholders while widget data refreshes or images load.
- [ ] LAUNCH-010 — Prevent rapid widget actions from launching duplicate app routes or tasks.
- [ ] LAUNCH-011 — Test deep links from each widget action for signed-in and signed-out states.
- [ ] LAUNCH-012 — Keep widget text legible across launcher themes, font scales, and sizes.
- [ ] LAUNCH-013 — Define refresh behavior after relevant user settings change in the app.
- [ ] LAUNCH-014 — Audit widget background work against platform scheduling and rate limits.
- [ ] LAUNCH-015 — Add automated or repeatable manual checks for widget layouts and actions.

### Home dashboard and daily overview inventory
- [ ] HOME-001 — Let users hide, reorder, and restore dashboard modules.
- [ ] HOME-002 — Keep dashboard recommendations from displacing user-pinned content unexpectedly.
- [ ] HOME-003 — Define a useful first-visit dashboard state before usage history exists.
- [ ] HOME-004 — Refresh dashboard sections independently so one failure does not blank the page.
- [ ] HOME-005 — Explain the source and freshness of time-sensitive dashboard information.
- [ ] HOME-006 — Avoid showing completed, expired, or already-dismissed actions as current.
- [ ] HOME-007 — Preserve scroll position when dashboard content refreshes.
- [ ] HOME-008 — Provide a compact dashboard layout for smaller screens and large text settings.
- [ ] HOME-009 — Make dashboard shortcuts route to the intended feature and preserve context.
- [ ] HOME-010 — Prevent repeated recommendations after a user dismisses or completes them.
- [ ] HOME-011 — Support a useful offline dashboard using clearly labeled cached data.
- [ ] HOME-012 — Respect quiet hours and user preferences in proactive dashboard prompts.
- [ ] HOME-013 — Define deterministic ordering when several dashboard modules have equal priority.
- [ ] HOME-014 — Test dashboard loading with partial, empty, stale, and failed section data.
- [ ] HOME-015 — Add controls to reset dashboard layout without clearing unrelated preferences.

### Discovery, search, and navigation inventory
- [ ] DISC-001 — Search across supported app content with explicit scope and filter controls.
- [ ] DISC-002 — Keep search results stable while metadata or remote content refreshes.
- [ ] DISC-003 — Show useful recovery when a query returns no results.
- [ ] DISC-004 — Preserve recent search terms only under a user-visible privacy setting.
- [ ] DISC-005 — Ensure clearing search history also removes local cached suggestions.
- [ ] DISC-006 — Handle keyboard submission, IME actions, and back navigation consistently.
- [ ] DISC-007 — Prevent stale search responses from replacing results for a newer query.
- [ ] DISC-008 — Add accessible descriptions for result type, relevance, and selected filters.
- [ ] DISC-009 — Define ranking behavior for exact matches, favorites, and recent items.
- [ ] DISC-010 — Make navigation destinations reachable through consistent labels and route patterns.
- [ ] DISC-011 — Restore the originating screen after returning from a search result.
- [ ] DISC-012 — Avoid exposing private conversation content in global search by default.
- [ ] DISC-013 — Validate deep links to missing, deleted, or unauthorized content.
- [ ] DISC-014 — Add tests for rapid query changes, empty input, and offline search.
- [ ] DISC-015 — Identify and remove navigation destinations that have no usable entry point.

### Routines, goals, and planning inventory
- [ ] ROUTINE-001 — Let users pause, edit, skip, and end a routine without losing its history.
- [ ] ROUTINE-002 — Define how recurring routines behave across daylight-saving and time-zone changes.
- [ ] ROUTINE-003 — Prevent duplicate reminders when a recurring schedule is edited or restored.
- [ ] ROUTINE-004 — Make routine completion reversible when a user taps by mistake.
- [ ] ROUTINE-005 — Distinguish planned, skipped, overdue, and completed routine states.
- [ ] ROUTINE-006 — Support routines with no fixed time and avoid implying they are overdue.
- [ ] ROUTINE-007 — Preserve routine progress when the app is offline or closed during completion.
- [ ] ROUTINE-008 — Explain which routine data is used to personalize future suggestions.
- [ ] ROUTINE-009 — Provide a clear way to disable a routine’s notifications without deleting it.
- [ ] ROUTINE-010 — Guard against overlapping routines and conflicting reminder schedules.
- [ ] ROUTINE-011 — Make goal progress calculations transparent and consistent across screens.
- [ ] ROUTINE-012 — Define data migration for routine schedule and progress changes.
- [ ] ROUTINE-013 — Ensure routine suggestions can be dismissed and do not return immediately.
- [ ] ROUTINE-014 — Test routine behavior after device reboot, restore, and account change.
- [ ] ROUTINE-015 — Let users export or delete routine history independently from chat history.

### Interactive activities and mini-games inventory
- [ ] GAME-001 — Define pause, resume, exit, and restart behavior for every activity.
- [ ] GAME-002 — Prevent scores or rewards from being granted more than once after retries.
- [ ] GAME-003 — Preserve activity state safely when the app is backgrounded or interrupted.
- [ ] GAME-004 — Keep difficulty progression understandable and adjustable where appropriate.
- [ ] GAME-005 — Make instructions available before play and accessible during replay.
- [ ] GAME-006 — Support reduced motion and clear visual alternatives to timed effects.
- [ ] GAME-007 — Ensure activities remain usable with large text, screen readers, and touch alternatives.
- [ ] GAME-008 — Define fair outcomes when a round ends because of app lifecycle interruption.
- [ ] GAME-009 — Keep reward rules visible and consistent between activity and inventory screens.
- [ ] GAME-010 — Prevent reward duplication when results are submitted after a network retry.
- [ ] GAME-011 — Provide a no-pressure exit path without penalizing unfinished activity.
- [ ] GAME-012 — Test game timers and scoring at boundary values and under device load.
- [ ] GAME-013 — Handle unavailable assets without blocking the activity or corrupting progress.
- [ ] GAME-014 — Ensure activities do not trigger audio while device mute or app sound settings prohibit it.
- [ ] GAME-015 — Separate cosmetic rewards from paid items and explain unlock requirements clearly.

### User profile and preference management inventory
- [ ] PROFILE-001 — Group profile and preference settings by clear user goals rather than implementation.
- [ ] PROFILE-002 — Show unsaved changes and confirm before discarding multi-field edits.
- [ ] PROFILE-003 — Define precedence between device settings, account settings, and feature-specific overrides.
- [ ] PROFILE-005 — Validate profile fields consistently at entry, save, and sync boundaries.
- [ ] PROFILE-006 — Keep profile edits isolated from another signed-in account on shared devices.
- [ ] PROFILE-007 — Explain which profile fields influence recommendations or generated responses.
- [ ] PROFILE-008 — Ensure preference changes take effect promptly across active screens.
- [ ] PROFILE-009 — Resolve concurrent profile edits without silently discarding the newest user change.
- [ ] PROFILE-010 — Distinguish required account details from optional personalization fields.
- [ ] PROFILE-011 — Provide a clear reset path for preferences with an accurate preview of impact.
- [ ] PROFILE-012 — Avoid collecting profile fields that do not support a clear user-facing purpose.
- [ ] PROFILE-013 — Test profile editing with offline saves, failed sync, and process restoration.
- [ ] PROFILE-014 — Keep profile export and deletion behavior consistent with the privacy controls.
- [ ] PROFILE-015 — Ensure profile summaries do not reveal sensitive details in public or shared surfaces.

### Firebase and cloud-data operations inventory
- [ ] FIREBASE-001 — Document ownership and schema for each Firestore collection used by the app.
- [ ] FIREBASE-002 — Review Firestore rules against signed-in, signed-out, and cross-account access cases.
- [ ] FIREBASE-003 — Test security rules with automated allow and deny cases for sensitive documents.
- [ ] FIREBASE-004 — Define behavior for offline writes that later conflict with server state.
- [ ] FIREBASE-005 — Review query patterns against deployed indexes and expected data growth.
- [ ] FIREBASE-006 — Bound broad collection reads and paginate potentially large results.
- [ ] FIREBASE-008 — Define consistent server timestamps and client clock-skew handling.
- [ ] FIREBASE-010 — Set retry and backoff policies for transient Firestore and Auth failures.
- [ ] FIREBASE-011 — Separate development, staging, and production Firebase resources explicitly.
- [ ] FIREBASE-012 — Validate Firebase initialization and feature behavior when configuration is missing.
- [ ] FIREBASE-013 — Monitor quota-sensitive reads, writes, listeners, and scheduled operations.
- [ ] FIREBASE-014 — Define retention and cleanup for abandoned, expired, and orphaned cloud records.
- [ ] FIREBASE-015 — Add integration tests for account isolation, sync conflict, and deletion propagation.

### Observability and diagnostics inventory

### Media asset pipeline and delivery inventory
- [ ] ASSET-001 — Maintain a machine-checkable manifest for asset identifiers, formats, and dimensions.
- [ ] ASSET-002 — Detect missing, duplicate, and unreferenced assets during validation.
- [ ] ASSET-003 — Define image and audio size budgets for install and download packages.
- [ ] ASSET-004 — Generate appropriate density and resolution variants for supported devices.
- [ ] ASSET-005 — Validate audio encoding, duration, sample rate, and playback compatibility.
- [ ] ASSET-006 — Keep attribution and usage permissions linked to each third-party asset.
- [ ] ASSET-007 — Verify cache keys change when remote assets are replaced.
- [ ] ASSET-008 — Define cache size limits, eviction policy, and user-visible download controls.
- [ ] ASSET-009 — Avoid decoding oversized media on the UI thread or at unnecessary resolution.
- [ ] ASSET-010 — Provide placeholders and retry controls for corrupt or incomplete downloads.
- [ ] ASSET-011 — Check asset filenames and metadata for accidental sensitive or internal information.
- [ ] ASSET-012 — Make asset packaging deterministic across local and CI release builds.
- [ ] ASSET-013 — Test media rendering with missing files, unsupported formats, and low memory.
- [ ] ASSET-014 — Define offline availability expectations for each media-dependent feature.
- [ ] ASSET-015 — Audit startup and navigation for accidental eager loading of unused media.

### Startup, configuration, and dependency readiness inventory
- [ ] BOOT-001 — Document the startup dependency graph and which services are required versus optional.
- [ ] BOOT-002 — Show a recoverable error when a required startup dependency cannot initialize.
- [ ] BOOT-003 — Keep optional service initialization from blocking first usable content.
- [ ] BOOT-004 — Guard startup initialization against duplicate invocation after hot restart or resume.
- [ ] BOOT-005 — Define timeout and retry policy for each remote startup dependency.
- [ ] BOOT-006 — Validate environment configuration before packaging a release artifact.
- [ ] BOOT-007 — Prevent development endpoints and test credentials from entering production builds.
- [ ] BOOT-008 — Add a startup smoke test for missing permissions, offline mode, and expired auth.
- [ ] BOOT-009 — Ensure initialization errors retain actionable diagnostic context after recovery.
- [ ] BOOT-010 — Make startup sequencing deterministic for services with ordering dependencies.
- [~] BOOT-011 — Measure startup work and defer noncritical initialization where possible.    
  <!-- Splash no longer blocks first usable content on a fixed timer. Deferring non-critical service bootstrap is still open. -->
  <!-- Splash no longer blocks first usable content on a fixed timer. Still open: deferring non-critical service bootstrap. -->
- [ ] BOOT-012 — Define safe behavior when an app update changes required local data formats.
- [ ] BOOT-013 — Detect unsupported configuration combinations before users enter affected features.
- [ ] BOOT-014 — Ensure feature flags have documented defaults when remote config is unavailable.
- [ ] BOOT-015 — Test clean install, upgrade install, and restore startup paths independently.

## Final backlog guidance

- Prioritize issues by user value, risk, and maintenance burden.
- Separate bug-fix work from roadmap investments and new feature work.
- Review this document regularly with product, design, and engineering leads.
- Keep the backlog large enough to cover edge cases, but focused enough to be actionable.
- Treat the app’s UI quality, platform reliability, AI trust, and security as first-class roadmap items.

### Startup, configuration, and dependency readiness inventory

### User-managed companion memory inventory

### Character consistency and customization inventory
- [ ] INV-CHAR-001 — Unify WaifuProfile and CustomPersona models: They need a unified interface to hook into `WaifuProfileApplier`.
- [ ] INV-CHAR-003 — Extract hardcoded persona prompts from PersonaProvider: Move prompts for 'Miku', 'Custom', 'Tsundere', 'Shy', and 'Yandere' to a config file.
- [ ] INV-CHAR-005 — Migrate static WaifuProfiles to a dynamic data source: Refactor hardcoded predefined waifus to load from a JSON config or database.
