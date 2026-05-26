import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

/// 🔐 Biometric Authentication Service
class BiometricService {
  BiometricService._();
  static final BiometricService instance = BiometricService._();

  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> canAuthenticate() async {
    final bool canAuthenticateWithBiometrics = await _auth.canCheckBiometrics;
    final bool canAuthenticate = canAuthenticateWithBiometrics || await _auth.isDeviceSupported();
    return canAuthenticate;
  }

  Future<bool> authenticate({required String reason}) async {
    try {
      if (!await canAuthenticate()) return true; 

      return await _auth.authenticate(
        localizedReason: reason,
        authMessages: const [], 
      );
    } on PlatformException catch (e) {
      if (kDebugMode) print('Biometric Error: ${e.message}');
      return false;
    }
  }
}
