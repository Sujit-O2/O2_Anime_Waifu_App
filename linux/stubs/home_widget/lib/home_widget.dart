class HomeWidget {
  static Future<bool> saveWidgetData<T>(String id, T? value) async => true;
  static Future<T?> getWidgetData<T>(String id) async => null;
  static Future<bool> registerInteractivityCallback(Function callback) async => true;
  static Future<bool> updateWidget({String? name, String? iOSName, String? androidName, String? qualifiedAndroidName}) async => true;
  static Future<void> setAppGroupId(String groupId) async {}
  static Future<List<Map<String, dynamic>>> getInstalledWidgets() async => [];
  static Future<void> saveWidgetDataList<T>({required String id, required List<String> values}) async {}
}
