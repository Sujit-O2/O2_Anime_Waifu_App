import 'dart:async';
import 'dart:io';

import '../platform_adapter.dart';

/// Linux system information service using /proc and system commands.
class LinuxSystemInfo {
  /// Get current system information.
  Future<SystemInfo> getInfo() async {
    final results = await Future.wait([
      _getBatteryInfo(),
      _getNetworkInfo(),
      _getCpuUsage(),
      _getRamUsage(),
      _getOsVersion(),
    ], eagerError: true);

    return SystemInfo(
      batteryLevel: results[0] as double?,
      isCharging: null, // Could parse from /sys/class/power_supply/
      networkType: results[1] as String?,
      cpuUsage: results[2] as double?,
      ramUsageMb: results[3] as double?,
      osVersion: results[4] as String?,
    );
  }

  Future<double?> _getBatteryInfo() async {
    try {
      // Try upower first
      final result = await Process.run('upower', ['-e']);
      if (result.exitCode == 0) {
        final lines = result.stdout.toString().split('\n');
        for (final line in lines) {
          if (line.contains('/battery/')) {
            final detail = await Process.run('upower', ['-i', line.trim()]);
            if (detail.exitCode == 0) {
              final match = RegExp(r'percentage:\s+(\d+)%').firstMatch(detail.stdout);
              if (match != null) {
                return double.tryParse(match.group(1)!);
              }
            }
          }
        }
      }

      // Fallback: read from /sys
      final file = File('/sys/class/power_supply/BAT0/capacity');
      if (await file.exists()) {
        final content = await file.readAsString();
        return double.tryParse(content.trim());
      }
    } catch (_) {}
    return null;
  }

  Future<String?> _getNetworkInfo() async {
    try {
      final result = await Process.run('nmcli', ['-t', '-f', 'TYPE,STATE', 'connection', 'show', '--active']);
      if (result.exitCode == 0) {
        final lines = result.stdout.toString().split('\n');
        for (final line in lines) {
          if (line.startsWith('wifi:activated')) return 'WiFi';
          if (line.startsWith('ethernet:activated')) return 'Ethernet';
          if (line.startsWith('vpn:activated')) return 'VPN';
        }
      }
    } catch (_) {}

    // Fallback: check if connected via /proc
    try {
      final file = File('/proc/net/if_inet6');
      if (await file.exists()) {
        return 'Connected';
      }
    } catch (_) {}

    return null;
  }

  Future<double?> _getCpuUsage() async {
    try {
      final result = await Process.run('grep', ['cpu ', '/proc/stat']);
      if (result.exitCode == 0) {
        final parts = result.stdout.toString().trim().split(RegExp(r'\s+'));
        if (parts.length >= 5) {
          final idle = double.tryParse(parts[4]) ?? 0;
          final total = parts.sublist(1).map((s) => double.tryParse(s) ?? 0).reduce((a, b) => a + b);
          if (total > 0) {
            return ((total - idle) / total * 100);
          }
        }
      }
    } catch (_) {}
    return null;
  }

  Future<double?> _getRamUsage() async {
    try {
      final result = await Process.run('free', ['-m']);
      if (result.exitCode == 0) {
        final match = RegExp(r'^Mem:\s+(\d+)\s+(\d+)').firstMatch(result.stdout);
        if (match != null) {
          return double.tryParse(match.group(2)!);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<String?> _getOsVersion() async {
    try {
      final result = await Process.run('uname', ['-r']);
      if (result.exitCode == 0) {
        return result.stdout.toString().trim();
      }
    } catch (_) {}
    return null;
  }
}
