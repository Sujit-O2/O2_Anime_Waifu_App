# Observability Policy

## Event contract

Structured local records use UTC timestamps, severity (`debug`, `info`, `warn`,
`error`), category, event name, an optional operation correlation ID, and a
bounded field map. Standard categories are `startup`, `navigation`, `network`,
`storage`, `security`, `performance`, `feature`, and `general`. Correlation IDs
are generated per operation and never contain account identifiers.

`AppLogger.measure` records operation start, outcome, elapsed milliseconds, and
budget overruns. Network and storage outcomes are counted separately as
`success`, `failure`, or `cancelled`. Cancellation is not included in the
failure numerator. The logger omits free-form error messages from structured
fields, applies `SecureLog` redaction, and rejects fields likely to contain user
content or identity.

## Collection and privacy

- Analytics is opt-in and defaults to disabled. Analytics writes use a
  pseudonymous account hash; they do not include message bodies, error text, or
  stack traces.
- Crash reporting follows the user's Crash Reporting setting. Consent is loaded
  before global error handlers are installed. Revocation disables Crashlytics
  collection and removes persisted local crash/error logs.
- Crash reports contain a safe error type, a redacted stack, and a redacted
  reason. A failed diagnostics upload is swallowed and is never reported through
  the same diagnostics channel.
- Local log buffers are bounded and expire after seven days. The live buffer is
  capped at 3,000 entries; low-priority records are capped at 120 per tag per
  minute. Warnings and errors are not sampled. The in-memory previous-hour
  buffer is replaced on each rotation.
- Crash-report history is capped at 100 records and seven days. Error history
  is capped at 500 records and seven days.
- Manually shared support reports require a preview and explicit confirmation.
  They include safe structured fields and counts, not log messages, route names,
  tags, or conversation content.
- Access to Crashlytics, Firebase analytics, and exported diagnostics is limited
  to maintainers who need it. The engineering owner reviews access quarterly and
  whenever a maintainer's role changes.

Turning collection off stops future remote collection; previously uploaded
provider-side data follows the configured provider retention and deletion
controls. Local diagnostics can be cleared from Privacy Controls.

## Budgets and alert ownership

These are initial operational thresholds. Evaluate rates only after the minimum
sample count to avoid alerts from tiny cohorts.

| Signal | Initial threshold | Window / minimum sample | Owner |
| --- | --- | --- | --- |
| Crash-free sessions | Below 99.5% | 24 hours / 100 sessions | Release maintainer |
| Android ANR rate | Above 0.47% | 24 hours / 100 sessions | Android maintainer |
| First rendered frame | P95 above 3,000 ms | 15 minutes / 50 launches | Startup maintainer |
| Route transition | Above 1,000 ms | Per completed transition | Owning feature maintainer |
| Firestore operation | Above 5,000 ms | Per operation | Data-layer maintainer |
| Offline-cache operation | Above 2,000 ms | Per operation | Data-layer maintainer |
| Operation failures | Above 5% | 15 minutes / 50 non-canceled operations | On-call maintainer |

The app records local budget events and outcome counts. Provider dashboards and
alert delivery must use the same thresholds; changing a threshold requires an
update to this table and the corresponding dashboard rule.

## Dashboard questions

| Dashboard panel | Question answered | Owner |
| --- | --- | --- |
| Crash and ANR health | Did the latest release increase crashes or hangs? | Release maintainer |
| Startup and navigation | Are users waiting too long before the first screen or between routes? | Startup and feature maintainers |
| Network outcomes | Which network operations fail or exceed their latency budget, excluding cancellations? | API maintainer |
| Storage outcomes | Are local cache persistence and restore reliable and within budget? | Data-layer maintainer |
| Consent and collection | Are remote analytics/crash events being recorded only for opted-in users? | Privacy owner |
| Telemetry pipeline | Is reporting available without generating recursive diagnostic failures? | On-call maintainer |

## Operational response

For an alert, identify the affected release and operation category, compare the
signal with the previous 24-hour baseline, and check whether the issue is a
failure, cancellation, or latency regression. Avoid copying raw logs or
conversation data into tickets. Share only the user-reviewed diagnostic report
when additional context is required. Record the incident owner, mitigation, and
follow-up test in the incident tracker.