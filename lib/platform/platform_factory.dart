import 'dart:io';

import 'platform_adapter.dart';
import 'linux/linux_adapter.dart';
import 'android/android_adapter.dart';
import 'stub/stub_adapter.dart';

/// Creates the appropriate [PlatformAdapter] for the current OS.
PlatformAdapter createPlatformAdapter() {
  if (Platform.isLinux) return LinuxAdapter();
  if (Platform.isAndroid) return AndroidAdapter();
  return StubAdapter();
}

/// Global platform adapter instance. Initialized once at app startup.
late PlatformAdapter platformAdapter;
