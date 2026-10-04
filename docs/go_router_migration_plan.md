# go_router migration plan (N9 — deferred, foundation only)

Status: **deferred / documented**. No `go_router` dependency was added and no
screen was migrated. This document describes the phased plan and the
prerequisite groundwork that already landed in `lib/core/router/app_router.dart`.

## Why the migration is not done in one pass

`AppRouter` is the app's single navigation registry:

| Fact | Value |
| --- | --- |
| Named route constants | ~300 (`AppRouter.chat`, `AppRouter.appDrawer`, …) |
| Entries in `AppRouter.routes` | ~300 |
| Screens pushed with `Navigator.pushNamed(context, AppRouter.x)` | hundreds, spread over the drawer, the launcher, home widgets, chat and notification handlers |
| Screens pushed with an explicit `MaterialPageRoute` | many more (see `AppRouter.argTakingScreens`) |
| Route names persisted outside the code | yes — FCM payloads carry a route **name** (`FcmService._pushRoute` → `AppRouter.onGenerateRoute(RouteSettings(name: route))`) |

Converting that in one pass would touch essentially every screen in the app, and
a partially migrated tree (mixed `Navigator` + `GoRouter`) is the failure mode
that is hardest to debug: pushes would be split across two navigators, back
behaviour would differ per screen, and notification deep links would silently
resolve to nothing. The work is therefore staged, with a rollback point after
every stage.

## What already landed (foundation)

1. **`AppRouteSpec` + `AppRouter.routeSpecs`** — a machine-readable map of every
   named route (`name`, `builder`, `requiresArgs`) derived from
   `AppRouter.routes`, so it can never drift from the live registry.
2. **`AppRouter.argTakingScreens`** — the documented inventory of screens that
   cannot be built from a route name alone (`AnimatedSplashScreen`, `HubPage`,
   `MorningGreetingCard`). Today no *registered* route takes arguments; this list
   is where the ones added during the migration go.
3. **`AppRouter.legacyRouteRedirects` + `resolveRouteName()`** — the
   rename-safe redirect table, consulted by `onGenerateRoute`. Empty today, so it
   is an identity lookup; it exists so a route can move from `'/chat'` to
   `'/chat'`-style path URLs later without breaking in-flight notifications.
4. **`PageTransitionsTheme` in `AppThemes._build`** (N8) — the app now has one
   transition source, which is exactly what `GoRouter`'s
   `pageBuilder`/`CustomTransitionPage` has to reuse so the migration does not
   change the feel of navigation.

## Phase 1 — inventory (done above, extend per section)

- For every screen the app pushes by name, record: route name, screen class,
  whether it needs arguments, and who pushes it (drawer / launcher / notification
  / deep link).
- Acceptance: `routeSpecs` is generated, `requiresArgs` is reviewed by hand, and
  `argTakingScreens` lists every screen reached without a route name.
- Rollback: nothing to roll back; the additions are inert.

## Phase 2 — redirect + deep-link compatibility layer

Goal: make old route *names* keep working after they are renamed.

- Keep `AppRouter.onGenerateRoute(RouteSettings(name: …))` as the compatibility
  entry point used by `FcmService`. It already resolves through
  `resolveRouteName`, so:
  1. add the new path (`'/gifts'`) to `AppRouter.routes` and the old name
     (`'/virtual-gift-shop'`) to `legacyRouteRedirects`;
  2. keep the old constant so existing `pushNamed` call sites still compile.
- Notification payloads keep sending route names; no server change is required.
  When the server later switches to paths, the same table is reused, because
  `resolveRouteName` only maps strings.
- Acceptance: for every previously shipped route name,
  `AppRouter.onGenerateRoute(RouteSettings(name: name))` still returns a
  pushable route. This is what a regression test in
  `test/core/route_registry_test.dart` should be extended to cover.
- Rollback: delete the redirect entries; no caller changed.

## Phase 3 — per-section adoption

Adopt `go_router` one top-level section at a time, keeping the rest on the
existing `Navigator`:

1. Ship `go_router` with a single `GoRouter` whose root `Navigator` is keyed by
   the app shell; the legacy `MaterialApp.routes`/`onGenerateRoute` stay in place
   for not-yet-migrated sections (a `GoRouter` can wrap a legacy navigator via
   `parentNavigatorKey`).
2. Migrate in this order (lowest fan-out first, so routing regressions are easy
   to attribute):
   - utilities / games / ai_tools leaves (single `pushNamed` call sites),
   - launcher + drawer (`AppDrawerPage`, `O2LauncherHome`),
   - media / search / admin,
   - chat and everything it pushes (last: highest fan-out).
3. Per section: declare a `GoRoute` per `AppRouteSpec`, pass arguments through
   typed constructors (no `RouteSettings.arguments` maps), and delete the
   `AppRouter.routes` entry in the same commit — `routeSpecs` makes the
   "is this still registered?" question answerable in one grep.
4. Redirects stay in place until the section has shipped in release, then the
   old constant and its redirect entry are removed together.

Argument-passing strategy:

- Today every registered route takes no arguments, which is what makes this
  tractable. Screens that need data get it from the provider layer
  (`ChatProvider.messages`, `SettingsProvider`, …) or from a typed `extra` at the
  call site during migration.
- New argument-taking routes must be declared with typed constructor arguments
  **and** registered in `AppRouter.argTakingScreens` while the legacy navigator
  still exists, so both worlds can reach them.

Testing strategy:

- `test/core/route_registry_test.dart` — registry/specs/redirect invariants
  (extend with a "every legacy name still resolves" sweep).
- Per-section navigation tests: `GoRouter` with `initialLocation`, asserting the
  target widget and the back stack depth.
- Keep the existing widget tests green; a migrated screen must not change
  semantics labels or keys, otherwise N6-style accessibility coverage silently
  regresses.

Rollback point per section: the `GoRouter` addition is behind a single
`MaterialApp.router` / `routes` switch (one line in `lib/main.dart`). Reverting
that line restores the Navigator 1.0 behaviour for everything, and the section's
`GoRoute` entries can then be removed at leisure.

## Phase 4 — remove `onGenerateRoute`

Only once every screen is migrated and every legacy name has been redirected
(and one release has shipped with the new router):

- delete `onGenerateRoute` and `routes`, replace the notification deep-link call
  site in `FcmService` with the `GoRouter`'s `routerDelegate`
  (`routerDelegate.goNamed(...)` or `appLinkState`),
- keep `legacyRouteRedirects` permanently (it is the compatibility contract with
  pushes already in flight on users' devices).