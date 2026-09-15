class FlutterLocalNotificationsPlugin {
  Future<bool> initialize({dynamic settings, dynamic onDidReceiveNotificationResponse, dynamic onDidReceiveBackgroundNotificationResponse}) async => true;
  Future<void> show({int? id, String? title, String? body, NotificationDetails? notificationDetails, String? payload}) async {}
  Future<void> cancel(int id, {String? tag}) async {}
  Future<void> cancelAll() async {}
  Future<List<PendingNotificationRequest>> pendingNotificationRequests() async => [];
  T? resolvePlatformSpecificImplementation<T>() => null;
}

class InitializationSettings {
  final AndroidInitializationSettings? android;
  final DarwinInitializationSettings? iOS;
  final DarwinInitializationSettings? macOS;
  final LinuxInitializationSettings? linux;
  const InitializationSettings({this.android, this.iOS, this.macOS, this.linux});
}

class AndroidInitializationSettings {
  final String defaultIconName;
  const AndroidInitializationSettings(this.defaultIconName);
}

class DarwinInitializationSettings {
  final bool requestAlertPermission;
  final bool requestBadgePermission;
  final bool requestSoundPermission;
  const DarwinInitializationSettings({this.requestAlertPermission = true, this.requestBadgePermission = true, this.requestSoundPermission = true});
}

class LinuxInitializationSettings {
  final LinuxNotificationDetails? standard;
  const LinuxInitializationSettings({this.standard});
}

class LinuxNotificationDetails {}

class NotificationDetails {
  final AndroidNotificationDetails? android;
  final DarwinNotificationDetails? iOS;
  final DarwinNotificationDetails? macOS;
  const NotificationDetails({this.android, this.iOS, this.macOS});
}

class AndroidNotificationDetails {
  final String channelId;
  final String channelName;
  final String? channelDescription;
  final dynamic importance;
  final dynamic priority;
  final bool? playSound;
  final bool? enableVibration;
  final bool? enableLights;
  final dynamic icon;
  final dynamic largeIcon;
  final dynamic color;
  final String? ticker;
  final StyleInformation? styleInformation;
  final Int64List? vibrationPattern;
  final AndroidNotificationCategory? category;
  final String? tag;
  final dynamic sound;
  final bool? ongoing;
  final bool? autoCancel;
  final int? when;
  final Int64List? timelineIndeterminate;
  final bool? showWhen;
  final bool? chronometerCountDown;
  final int? startMin;
  final int? timeoutAfter;
  final bool? usesChronometer;
  final dynamic ledColor;
  final int? ledOnMs;
  final int? ledOffMs;
  const AndroidNotificationDetails(this.channelId, this.channelName, {
    this.channelDescription, this.importance, this.priority, this.playSound,
    this.enableVibration, this.enableLights, this.icon, this.largeIcon,
    this.color, this.ticker, this.styleInformation, this.vibrationPattern,
    this.category, this.tag, this.sound, this.ongoing, this.autoCancel,
    this.when, this.timelineIndeterminate, this.showWhen, this.chronometerCountDown,
    this.startMin, this.timeoutAfter, this.usesChronometer, this.ledColor,
    this.ledOnMs, this.ledOffMs,
  });
}

class DarwinNotificationDetails {
  final String? presentAlert;
  final String? presentBadge;
  final String? presentSound;
  const DarwinNotificationDetails({this.presentAlert, this.presentBadge, this.presentSound});
}

class PendingNotificationRequest {
  final int id;
  final String? title;
  final String? body;
  const PendingNotificationRequest({required this.id, this.title, this.body});
}

class AndroidNotificationChannel {
  final String id;
  final String name;
  final String? description;
  final dynamic importance;
  final bool? playSound;
  final dynamic sound;
  final bool? enableVibration;
  final bool? enableLights;
  final dynamic ledColor;
  const AndroidNotificationChannel(this.id, this.name, {
    this.description, this.importance, this.playSound, this.sound,
    this.enableVibration, this.enableLights, this.ledColor,
  });
}

class RawResourceAndroidNotificationSound {
  final String sound;
  const RawResourceAndroidNotificationSound(this.sound);
}

class ByteArrayAndroidBitmap {
  final dynamic bytes;
  const ByteArrayAndroidBitmap(this.bytes);
}

class BigPictureStyleInformation extends StyleInformation {
  final dynamic largeIcon;
  final dynamic bigPicture;
  final String? contentTitle;
  final String? summaryText;
  BigPictureStyleInformation(this.bigPicture, {dynamic largeIcon, this.contentTitle, this.summaryText}) : largeIcon = largeIcon;
}

class StyleInformation {
  const StyleInformation();
}

enum Importance { none, min, low, defaultImportance, high, max }

extension ImportanceExt on Importance {
  int get value => index;
}

enum Priority { min, low, defaultPriority, high, max }
enum AndroidNotificationCategory { alarm, email, error, event, message, navigation, phoneCall, progress, recommendation, social, status, system, transport }

class NotificationResponse {
  final int? id;
  final String? payload;
  const NotificationResponse({this.id, this.payload});
}

class AndroidFlutterLocalNotificationsPlugin {
  Future<bool> createNotificationChannel(AndroidNotificationChannel channel) async => true;
}

class Int64List {
  final List<int> _data;
  Int64List._(this._data);
  static Int64List fromList(List<int> list) => Int64List._(list);
  List<int> toList() => _data;
  int operator [](int index) => _data[index];
  int get length => _data.length;
}
