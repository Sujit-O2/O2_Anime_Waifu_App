# O2 Waifu App — Test Suite Documentation

## Running Tests Locally

```bash
# Unit + widget tests with coverage
flutter test --coverage

# Specific test file
flutter test test/services/local_cache_service_test.dart

# Integration tests (requires connected device/emulator)
flutter test integration_test/chat_flow_test.dart
```

## Test Structure

```
test/
├── core/           # Core framework tests (error_handler, extensions, etc.)
├── models/         # Data model unit tests
├── providers/      # State management tests
├── repositories/   # Repository layer tests
├── screens/        # Screen widget tests
├── services/       # Service unit tests
│   ├── ai/         # AI service tests
│   ├── audio_voice/# Voice/audio service tests
│   ├── email/      # Email service tests
│   └── notifications/
├── utils/          # Utility function tests
└── widgets/        # Widget tests (golden tests in test/goldens/)
```

## Firebase Test Lab (AI4)

Run integration tests on Firebase Test Lab across multiple screen sizes:

### Prerequisites

1. Install Firebase CLI: `npm install -g firebase-tools`
2. Login: `firebase login`
3. Set project: `firebase use --add`

### Build the instrumented test APK

```bash
# Build the app APK
flutter build apk --debug

# Build the test APK
flutter build apk --debug -t integration_test/chat_flow_test.dart
```

### Run on Test Lab

```bash
# Run on a matrix of devices
gcloud firebase test android run \
  --type instrumentation \
  --app build/app/outputs/flutter-apk/app-debug.apk \
  --test build/app/outputs/flutter-apk/app-debug.apk \
  --device model=Pixel4,version=30,locale=en,orientation=portrait \
  --device model=Pixel6,version=33,locale=en,orientation=portrait \
  --device model=oriole,version=31,locale=ar,orientation=portrait \
  --timeout 5m \
  --results-bucket gs://your-firebase-project-test-results \
  --results-dir run_$(date +%Y%m%d_%H%M%S)
```

### Screen sizes to test

| Device | Screen Size | Android Version |
|--------|-------------|-----------------|
| Pixel 4 | 5.7" FHD+ | 30 |
| Pixel 6 | 6.4" FHD+ | 33 |
| Pixel Tablet | 10.95" | 33 |
| Samsung Galaxy S21 | 6.2" | 31 |

### Checking for overflow errors

The test lab run will capture screenshots and log any `RenderOverflow` or
`FlexRenderObject` overflow exceptions. Review the test results in the
Firebase Console → Test Lab section.

## Coverage Threshold

CI enforces a minimum coverage of **15%** (see `.github/workflows/ci.yml`).

To view coverage locally:

```bash
flutter test --coverage
genhtml coverage/lcov.info -o coverage/html
open coverage/html/index.html
```

## Golden Tests

Golden tests live in `test/goldens/`. To update them:

```bash
flutter test --update-goldens
```

Always review golden diffs before committing — they should only change
intentionally when UI is updated.

## MethodChannel Mocking

Use `test/utils/method_channel_mocks.dart` to set up platform channel
mocks before any test that touches native plugins:

```dart
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  MethodChannelMocks.setUp();  // sets up all standard mocks

  test('my test', () { … });
}
```
