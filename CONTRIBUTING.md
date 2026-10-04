# Contributing

## Setup
1. Install Flutter 3.41.x (stable channel).
2. `cp .example.env .env` and fill in your API keys. Never commit `.env`.
3. `flutter pub get`

## Before opening a PR
- `dart format .`
- `flutter analyze` must pass with no issues
- `flutter test --coverage` — coverage must stay >= 5%

## Conventions
- Read API keys/config from `AppConfig` (`lib/core/app_config.dart`), not inline `dotenv.env[...]`.
- Catch specific exception types; avoid silent `catch (e) {}`.
- Put scripts in `tool/`, not `lib/`.
- New features need a test in `test/`.

## Security
- Report vulnerabilities privately to the maintainer, do not open public issues.
- If you accidentally commit a secret, rotate it immediately and purge from git history.
