import 'package:flutter/material.dart';
import 'package:flutter_device_apps/flutter_device_apps.dart';

bool vaultUnlockPolicy({
  required bool authenticated,
  required bool deviceSupported,
}) {
  return authenticated && deviceSupported;
}

List<AppInfo> sortVaultApps(List<AppInfo> apps) {
  final copy = List<AppInfo>.from(apps);
  copy.sort((a, b) {
    final aName = (a.appName ?? '').toLowerCase();
    final bName = (b.appName ?? '').toLowerCase();
    return aName.compareTo(bName);
  });
  return copy;
}

bool isVaultable(AppInfo app) {
  final pkg = app.packageName ?? '';
  final name = app.appName ?? '';
  return pkg.trim().isNotEmpty && name.trim().isNotEmpty;
}

class AppVaultPage extends StatelessWidget {
  const AppVaultPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('App Vault')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          ListTile(
            leading: Icon(Icons.lock_rounded),
            title: Text('Secure app vault'),
            subtitle: Text('Keep favorites here and unlock them when authenticated.'),
          ),
        ],
      ),
    );
  }
}
