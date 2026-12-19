import 'package:anime_waifu/core/router/app_router.dart';
import 'package:go_router/go_router.dart';

class NotificationDeepLink {
  const NotificationDeepLink._();

  static String? resolve(String? raw) =>
      AppRouter.resolveExternalRouteName(raw);

  static bool push(GoRouter router, String? raw) {
    final route = resolve(raw);
    if (route == null) return false;
    router.push(route);
    return true;
  }
}
