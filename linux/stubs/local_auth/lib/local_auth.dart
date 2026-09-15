class LocalAuthentication {
  Future<bool> get canCheckBiometrics async => false;
  Future<List<BiometricType>> get availableBiometrics async => [];
  Future<bool> authenticate({required String localizedReason, Iterable<AuthMessages>? authMessages, AuthenticationOptions? options}) async => false;
  Future<bool> isDeviceSupported() async => false;
}
enum BiometricType { face, fingerprint, iris, weak, strong }
class AuthenticationOptions { final bool stickyAuth; final bool useErrorDialogs; final bool sensitiveTransaction; const AuthenticationOptions({this.stickyAuth = true, this.useErrorDialogs = true, this.sensitiveTransaction = true}); }
class AuthMessages { const AuthMessages(); }
