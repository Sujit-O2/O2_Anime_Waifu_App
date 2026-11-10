import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_device_apps/flutter_device_apps.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import 'package:anime_waifu/core/cache/prefs_cache.dart';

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

class AppVaultPage extends StatefulWidget {
  const AppVaultPage({super.key});

  @override
  State<AppVaultPage> createState() => _AppVaultPageState();
}

class _AppVaultPageState extends State<AppVaultPage>
    with WidgetsBindingObserver {
  static const String _savedPackagesKey = 'app_vault_saved_packages_v1';
  final LocalAuthentication _auth = LocalAuthentication();
  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: true),
  );

  List<String> _savedPackages = const [];
  List<AppInfo> _vaultedApps = const [];
  bool _unlocked = false;
  bool _busy = false;
  bool _storageReady = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreSavedPackages();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      if (_unlocked && mounted) _lock();
    }
  }

  Future<bool> _authenticate() async {
    if (_busy || !_storageReady) return false;
    setState(() {
      _busy = true;
      _error = null;
    });

    var supported = false;
    var authenticated = false;
    try {
      supported = await _auth.isDeviceSupported();
      if (supported) {
        authenticated = await _auth.authenticate(
          localizedReason: 'Authenticate to open your private app shortcuts',
          persistAcrossBackgrounding: true,
        );
      }
    } catch (_) {
      authenticated = false;
    }

    final accepted = vaultUnlockPolicy(
      authenticated: authenticated,
      deviceSupported: supported,
    );
    if (!mounted) return false;
    setState(() {
      _busy = false;
      _unlocked = accepted;
      _error = accepted
          ? null
          : supported
          ? 'Authentication was cancelled or unavailable.'
          : 'Set up device authentication before using the App Vault.';
    });
    if (accepted) await _loadVaultedApps();
    return accepted;
  }

  Future<void> _restoreSavedPackages() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await _storage.read(key: _savedPackagesKey);
      if (saved != null) {
        final decoded = jsonDecode(saved);
        if (decoded is! List || decoded.any((item) => item is! String)) {
          throw const FormatException('Invalid app vault data');
        }
        _savedPackages = decoded.cast<String>();
      } else {
        final legacy =
            PrefsCache.getStringList(_savedPackagesKey) ?? const <String>[];
        await _storage.write(key: _savedPackagesKey, value: jsonEncode(legacy));
        await PrefsCache.remove(_savedPackagesKey);
        _savedPackages = legacy;
      }
      if (!mounted) return;
      setState(() {
        _storageReady = true;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _storageReady = false;
        _busy = false;
        _error = 'Secure storage is unavailable. The vault stays locked.';
      });
    }
  }

  Future<void> _loadVaultedApps() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final installed = await FlutterDeviceApps.listApps(
        includeSystem: false,
        onlyLaunchable: true,
        includeIcons: true,
      );
      final byPackage = <String, AppInfo>{
        for (final app in installed)
          if (isVaultable(app)) app.packageName!: app,
      };
      final apps = _savedPackages
          .map((packageName) => byPackage[packageName])
          .whereType<AppInfo>()
          .toList(growable: false);
      if (!mounted) return;
      setState(() {
        _vaultedApps = sortVaultApps(apps);
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _vaultedApps = const [];
        _busy = false;
        _error = 'Could not load installed apps on this device.';
      });
    }
  }

  Future<void> _manageApps() async {
    if (!await _authenticate() || !mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    List<AppInfo> installed;
    try {
      installed = await FlutterDeviceApps.listApps(
        includeSystem: false,
        onlyLaunchable: true,
        includeIcons: true,
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not read the installed app list.';
        });
      }
      return;
    }
    if (!mounted) return;

    final apps = sortVaultApps(installed.where(isVaultable).toList());
    final selected = Set<String>.of(_savedPackages);
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.78,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Choose private shortcuts',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(sheetContext, selected),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Choose apps to open from this authenticated screen.',
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: ListView.builder(
                    itemCount: apps.length,
                    itemBuilder: (context, index) {
                      final app = apps[index];
                      final packageName = app.packageName!;
                      final isSelected = selected.contains(packageName);
                      return CheckboxListTile(
                        value: isSelected,
                        title: Text(app.appName ?? packageName),
                        secondary: _AppIcon(app: app),
                        onChanged: (value) => setSheetState(() {
                          if (value ?? false) {
                            selected.add(packageName);
                          } else {
                            selected.remove(packageName);
                          }
                        }),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (result == null || !mounted) {
      setState(() => _busy = false);
      return;
    }
    final nextPackages = result.toList()..sort();
    try {
      await _storage.write(
        key: _savedPackagesKey,
        value: jsonEncode(nextPackages),
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = 'Could not securely save the app list.';
          _busy = false;
        });
      }
      return;
    }
    _savedPackages = nextPackages;
    await PrefsCache.remove(_savedPackagesKey);
    await _loadVaultedApps();
  }

  Future<void> _openApp(AppInfo app) async {
    final packageName = app.packageName;
    if (packageName == null || !isVaultable(app)) return;
    if (!await _authenticate()) return;
    try {
      final opened = await FlutterDeviceApps.openApp(packageName);
      if (!opened && mounted) {
        setState(() => _error = 'This app could not be opened.');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'This app could not be opened.');
    }
  }

  void _lock() {
    setState(() {
      _unlocked = false;
      _vaultedApps = const [];
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Vault'),
        actions: [
          if (_unlocked)
            IconButton(
              tooltip: 'Lock App Vault',
              onPressed: _lock,
              icon: const Icon(Icons.lock_rounded),
            ),
        ],
      ),
      body: _unlocked ? _buildUnlockedBody() : _buildLockedBody(),
    );
  }

  Widget _buildLockedBody() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_rounded, size: 56),
          const SizedBox(height: 16),
          const Text(
            'Private app shortcuts',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          const Text(
            'Authenticate to view and open the apps you saved here.',
            textAlign: TextAlign.center,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center),
            if (!_storageReady)
              TextButton(
                onPressed: _busy ? null : _restoreSavedPackages,
                child: const Text('Retry secure storage'),
              ),
          ],
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _busy || !_storageReady ? null : _authenticate,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.fingerprint_rounded),
            label: Text(_busy ? 'Checking…' : 'Unlock'),
          ),
        ],
      ),
    ),
  );

  Widget _buildUnlockedBody() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Saved apps',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _manageApps,
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: const Text('Manage'),
            ),
          ],
        ),
      ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      Expanded(
        child: _busy
            ? const Center(child: CircularProgressIndicator())
            : _vaultedApps.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    _savedPackages.isEmpty
                        ? 'No apps saved yet. Use Manage to add shortcuts.'
                        : 'Saved apps are no longer installed. Use Manage to update the list.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.builder(
                itemCount: _vaultedApps.length,
                itemBuilder: (context, index) {
                  final app = _vaultedApps[index];
                  return ListTile(
                    leading: _AppIcon(app: app),
                    title: Text(app.appName ?? 'App'),
                    subtitle: Text(app.packageName ?? ''),
                    trailing: const Icon(Icons.open_in_new_rounded),
                    onTap: _busy ? null : () => _openApp(app),
                  );
                },
              ),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16),
        child: Text(
          'This protects shortcuts inside O2. It does not hide installed apps from the device launcher.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12),
        ),
      ),
    ],
  );
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.app});

  final AppInfo app;

  @override
  Widget build(BuildContext context) {
    final bytes = app.iconBytes;
    if (bytes == null) return const Icon(Icons.apps_rounded);
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.memory(bytes, width: 40, height: 40, fit: BoxFit.cover),
    );
  }
}
