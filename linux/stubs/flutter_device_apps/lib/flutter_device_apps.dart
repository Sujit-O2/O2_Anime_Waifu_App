import 'dart:typed_data';

class FlutterDeviceApps {
  static Future<List<AppInfo>> listApps({bool includeSystemApps = false, bool includeAppIcons = false, bool includeSystem = false, bool onlyLaunchable = false, bool includeIcons = false}) async => [];
  static Future<AppInfo?> getApp(String packageName, {bool includeAppIcon = false, bool includeAppInfo = false}) async => null;
  static Future<bool> openApp(String packageName) async => false;
  static Future<bool> openAppSettings(String packageName) async => false;
  static Future<bool> canResolve(String packageName) async => false;
}

class AppInfo {
  final String? appName;
  final String? packageName;
  final bool? systemApp;
  final Uint8List? iconBytes;
  final int? iconSize;
  final AppType? appType;
  final String? versionName;
  final int? versionCode;
  const AppInfo({this.appName, this.packageName, this.systemApp, this.iconBytes, this.iconSize, this.appType, this.versionName, this.versionCode});
}

enum AppType { system, user, unknown }
