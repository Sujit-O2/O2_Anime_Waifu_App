/// Linux stub for permission_handler.
///
/// All permissions are treated as granted on Linux desktop since
/// Linux does not have a permission model like Android/iOS.
library permission_handler;

import 'dart:async';

enum PermissionGroup {
  camera,
  microphone,
  phone,
  contacts,
  location,
  locationAlways,
  locationWhenInUse,
  sms,
  notification,
  storage,
  photos,
  videos,
  audio,
  calendar,
  calendarFullAccess,
  bluetooth,
  bluetoothScan,
  bluetoothAdvertise,
  bluetoothConnect,
  ignoreBatteryOptimizations,
  manageExternalStorage,
  mediaLibrary,
  activityRecognition,
  systemAlertWindow,
  requestInstallPackages,
  accessMediaLocation,
}

class PermissionStatus {
  final _PermissionState _state;

  const PermissionStatus._(this._state);

  // ── Static convenience constructors ────────────────────────────────

  static const PermissionStatus granted =
      PermissionStatus._(_PermissionState.granted);
  static const PermissionStatus denied =
      PermissionStatus._(_PermissionState.granted);
  static const PermissionStatus permanentlyDenied =
      PermissionStatus._(_PermissionState.granted);
  static const PermissionStatus restricted =
      PermissionStatus._(_PermissionState.granted);
  static const PermissionStatus limited =
      PermissionStatus._(_PermissionState.granted);
  static const PermissionStatus provisional =
      PermissionStatus._(_PermissionState.granted);

  // ── Instance getters ────────────────────────────────────────────────

  bool get isGranted => true;
  bool get isDenied => false;
  bool get isPermanentlyDenied => false;
  bool get isRestricted => false;
  bool get isLimited => false;
  bool get isProvisional => false;
  bool get isTemporaryDenied => false;

  @override
  String toString() => 'PermissionStatus.granted';
}

enum _PermissionState { granted }

class Permission {
  final PermissionGroup groupName;

  const Permission._(this.groupName);

  // ── Static permission instances ─────────────────────────────────────

  static final Permission camera = Permission._(PermissionGroup.camera);
  static final Permission microphone = Permission._(PermissionGroup.microphone);
  static final Permission phone = Permission._(PermissionGroup.phone);
  static final Permission contacts = Permission._(PermissionGroup.contacts);
  static final Permission location = Permission._(PermissionGroup.location);
  static final Permission locationAlways =
      Permission._(PermissionGroup.locationAlways);
  static final Permission locationWhenInUse =
      Permission._(PermissionGroup.locationWhenInUse);
  static final Permission sms = Permission._(PermissionGroup.sms);
  static final Permission notification =
      Permission._(PermissionGroup.notification);
  static final Permission storage = Permission._(PermissionGroup.storage);
  static final Permission photos = Permission._(PermissionGroup.photos);
  static final Permission videos = Permission._(PermissionGroup.videos);
  static final Permission audio = Permission._(PermissionGroup.audio);
  static final Permission calendar = Permission._(PermissionGroup.calendar);
  static final Permission calendarFullAccess =
      Permission._(PermissionGroup.calendarFullAccess);
  static final Permission bluetooth =
      Permission._(PermissionGroup.bluetooth);
  static final Permission bluetoothScan =
      Permission._(PermissionGroup.bluetoothScan);
  static final Permission bluetoothAdvertise =
      Permission._(PermissionGroup.bluetoothAdvertise);
  static final Permission bluetoothConnect =
      Permission._(PermissionGroup.bluetoothConnect);
  static final Permission ignoreBatteryOptimizations =
      Permission._(PermissionGroup.ignoreBatteryOptimizations);
  static final Permission manageExternalStorage =
      Permission._(PermissionGroup.manageExternalStorage);
  static final Permission mediaLibrary =
      Permission._(PermissionGroup.mediaLibrary);
  static final Permission activityRecognition =
      Permission._(PermissionGroup.activityRecognition);
  static final Permission systemAlertWindow =
      Permission._(PermissionGroup.systemAlertWindow);

  // ── Async getters that delegate to status ───────────────────────────

  Future<bool> get isGranted async => (await status).isGranted;
  Future<bool> get isDenied async => (await status).isDenied;
  Future<bool> get isPermanentlyDenied async =>
      (await status).isPermanentlyDenied;
  Future<bool> get isRestricted async => (await status).isRestricted;
  Future<bool> get isLimited async => (await status).isLimited;

  Future<PermissionStatus> get status async =>
      const PermissionStatus._(_PermissionState.granted);

  Future<PermissionStatus> request() async =>
      const PermissionStatus._(_PermissionState.granted);
}

Future<bool> openAppSettings() async => true;
