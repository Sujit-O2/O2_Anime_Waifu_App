import 'package:firebase_auth/firebase_auth.dart';

/// AO11 — Admin panel exposure.
///
/// Gate every admin/cleanup screen behind this. Regular users (or signed-out
/// sessions) get `false` and must be routed away — never render
/// `firebase_cleanup_panel.dart` or destructive actions for them.
///
/// Representative wiring: `lib/screens/admin/admin_panel_page.dart`,
/// `firebase_cleanup_panel.dart` (see `AdminGate.ensureAdmin` in `initState`
/// / route guard).
abstract final class AdminGate {
  /// Hard-coded allowlist of admin UIDs (extend via Remote Config / custom
  /// claims in production; UIDs here are placeholders).
  static const Set<String> _adminUids = <String>{'ADMIN_UID_PLACEHOLDER'};

  /// True only for signed-in allowlisted admins.
  static bool get isAdmin {
    final user = // TODO(Architecture): Migrate FirebaseAuth.instance to DI
FirebaseAuth.instance.currentUser;
    if (user == null || user.uid.isEmpty) return false;
    // Custom-claim path (preferred when set by backend):
    // final adminClaim = user... -> kept simple: UID allowlist.
    return _adminUids.contains(user.uid);
  }

  /// Throws [AdminAccessDenied] when the caller is not an admin.
  static void ensureAdmin() {
    if (!isAdmin) throw const AdminAccessDenied();
  }
}

class AdminAccessDenied implements Exception {
  const AdminAccessDenied();
  @override
  String toString() => 'AdminAccessDenied: admin sign-in required';
}
