typedef Callback = void Function();

class AndroidAlarmManager {
  static Future<bool> initialize() async => true;
  static Future<bool> periodic(Duration period, int id, Callback callback, {bool wakeup = false, bool exact = false, bool rescheduleOnReboot = false}) async => true;
  static Future<bool> oneShot(Duration delay, int id, Callback callback, {bool wakeup = false, bool exact = false, bool allowWhileIdle = false}) async => true;
  static Future<bool> oneShotAt(DateTime time, int id, Callback callback, {bool wakeup = false, bool exact = false, bool allowWhileIdle = false}) async => true;
  static Future<bool> cancel(int id) async => true;
  static Future<bool> cancelAll() async => true;
}
