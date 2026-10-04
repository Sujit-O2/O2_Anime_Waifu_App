import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:firebase_auth/firebase_auth.dart';


/// User profile data stored in Firestore and cached locally.
/// Populated on first login via ProfileSetupPage, editable via ProfilePage.
class UserProfileService {
  static final UserProfileService instance = UserProfileService._();
  UserProfileService._();

  String _name = '';
  String _gender = '';
  DateTime? _dob;
  String _location = '';
  String _email = '';
  String _bio = '';
  String _avatarUrl = '';

  Timer? _syncTimer;
  bool _isDirty = false;

  // Getters
  String get name => _name;
  String get gender => _gender;
  DateTime? get dob => _dob;
  int get age {
    if (_dob == null) return 0;
    final now = DateTime.now();
    int age = now.year - _dob!.year;
    if (now.month < _dob!.month || (now.month == _dob!.month && now.day < _dob!.day)) {
      age--;
    }
    return age;
  }
  String get location => _location;
  String get email => _email;
  String get bio => _bio;
  String get avatarUrl => _avatarUrl;
  bool get isSetup => _name.isNotEmpty;

  String get displayName => _name.isNotEmpty ? _name : 'Darling';
  String get displayLocation => _location.isNotEmpty ? _location : 'Unknown';
  String get displayAge => age > 0 ? '$age' : '';

  /// Load profile from Firestore, fallback to SharedPreferences cache.
  Future<void> load() async {
    // Always load local cache first (survives reinstall if same device)
    await _loadLocal();

    try {
      final user = // TODO(Architecture): Migrate FirebaseAuth.instance to DI
FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Try Firestore — if it has data, overwrite local and re-cache
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('profile')
            .doc('info')
            .get()
            .timeout(const Duration(seconds: 5));

        if (doc.exists) {
          final data = doc.data();
          if (data == null) return;
          _name = data['name']?.toString() ?? _name;
          _gender = data['gender']?.toString() ?? _gender;
          _location = data['location']?.toString() ?? _location;
          _email = data['email']?.toString() ?? _email;
          _bio = data['bio']?.toString() ?? _bio;
          _avatarUrl = data['avatarUrl']?.toString() ?? _avatarUrl;
          final dobStr = data['dob']?.toString();
          if (dobStr != null && dobStr.isNotEmpty) {
            _dob = DateTime.tryParse(dobStr) ?? _dob;
          }
          await _saveLocal();
        }
      } catch (e, st) {
        AppLogger.debug('Auto', 'UserProfileService.load Firestore error: $e');
      }
    } catch (e, st) {
      AppLogger.debug('Auto', 'UserProfileService.load error: $e');
    }
  }

  /// Save profile to Firestore (Batched/Debounced) and locally.
  Future<void> save() async {
    await _saveLocal(); // Always save locally immediately
    _isDirty = true;
    
    _syncTimer?.cancel();
    _syncTimer = Timer(const Duration(seconds: 5), () => _syncToFirestore());
  }

  Future<void> _syncToFirestore() async {
    if (!_isDirty) return;
    try {
      final user = // TODO(Architecture): Migrate FirebaseAuth.instance to DI
FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('profile')
            .doc('info')
            .set({
          'name': _name,
          'gender': _gender,
          'dob': _dob?.toIso8601String() ?? '',
          'location': _location,
          'email': _email,
          'bio': _bio,
          'avatarUrl': _avatarUrl,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      _isDirty = false;
    } catch (e, st) {
      AppLogger.debug('Auto', 'UserProfileService.save error: $e');
    }
  }

  /// Update specific fields and save.
  Future<void> update({
    String? name,
    String? gender,
    DateTime? dob,
    String? location,
    String? email,
    String? bio,
    String? avatarUrl,
  }) async {
    if (name != null) _name = name;
    if (gender != null) _gender = gender;
    if (dob != null) _dob = dob;
    if (location != null) _location = location;
    if (email != null) _email = email;
    if (bio != null) _bio = bio;
    if (avatarUrl != null) _avatarUrl = avatarUrl;
    await save();
  }

  Future<void> _saveLocal() async {
    final prefs = PrefsCache.instance;
    await prefs.setString('user_profile_name', _name);
    await prefs.setString('user_profile_gender', _gender);
    await prefs.setString('user_profile_dob', _dob?.toIso8601String() ?? '');
    await prefs.setString('user_profile_location', _location);
    await prefs.setString('user_profile_email', _email);
    await prefs.setString('user_profile_bio', _bio);
    await prefs.setString('user_profile_avatar', _avatarUrl);
  }

  Future<void> _loadLocal() async {
    final prefs = PrefsCache.instance;
    _name = prefs.getString('user_profile_name') ?? '';
    _gender = prefs.getString('user_profile_gender') ?? '';
    final dobStr = prefs.getString('user_profile_dob') ?? '';
    if (dobStr.isNotEmpty) _dob = DateTime.tryParse(dobStr);
    _location = prefs.getString('user_profile_location') ?? '';
    _email = prefs.getString('user_profile_email') ?? '';
    _bio = prefs.getString('user_profile_bio') ?? '';
    _avatarUrl = prefs.getString('user_profile_avatar') ?? '';
  }

  /// Check if profile setup has been completed.
  Future<bool> isSetupComplete() async {
    final prefs = PrefsCache.instance;
    // Already completed via flag
    if (prefs.getBool('profile_setup_complete') == true) return true;
    // Already loaded with a name (from Firestore or local cache)
    if (_name.isNotEmpty) {
      await markSetupComplete();
      return true;
    }
    // Check Firestore with a SHORT timeout — if it hangs, assume existing user
    try {
      final user = // TODO(Architecture): Migrate FirebaseAuth.instance to DI
FirebaseAuth.instance.currentUser;
      if (user != null) {
        var docExists = false;
        Map<String, dynamic>? docData;
        try {
          final doc = await FirebaseFirestore.instance
              .collection('profiles')
              .doc(user.uid)
              .get()
              .timeout(const Duration(seconds: 5));
          docExists = doc.exists;
          docData = doc.data();
        } catch (_, st) {
          // Timeout or permission error — assume existing user
          await markSetupComplete();
          return true;
        }
        if (docExists) {
          if (docData != null) {
            _name = docData['name']?.toString() ?? '';
            _gender = docData['gender']?.toString() ?? '';
            _location = docData['location']?.toString() ?? '';
            _email = docData['email']?.toString() ?? '';
            _bio = docData['bio']?.toString() ?? '';
            _avatarUrl = docData['avatarUrl']?.toString() ?? '';
            final dobStr = docData['dob']?.toString();
            if (dobStr != null && dobStr.isNotEmpty) {
              _dob = DateTime.tryParse(dobStr);
            }
            await _saveLocal();
          }
          await markSetupComplete();
          return true;
        }
      }
    } catch (e, st) {
      AppLogger.debug('Auto', 'UserProfileService.isSetupComplete error: $e');
      await markSetupComplete();
      return true;
    }
    return false;
  }

  Future<void> markSetupComplete() async {
    final prefs = PrefsCache.instance;
    await prefs.setBool('profile_setup_complete', true);
  }

  /// Build the user info block for the AI system prompt.
  String buildSystemPromptBlock() {
    final parts = <String>[];
    if (_name.isNotEmpty) parts.add('Name: $_name');
    if (_gender.isNotEmpty) parts.add('Gender: $_gender');
    if (_dob != null) {
      parts.add('Born: ${_dob!.day} ${_monthName(_dob!.month)} ${_dob!.year}');
    }
    if (_location.isNotEmpty) parts.add('Location: $_location');
    if (parts.isEmpty) return '';
    return 'User Details (${parts.join(', ')}).';
  }

  String _monthName(int month) {
    const months = ['January','February','March','April','May','June',
      'July','August','September','October','November','December'];
    return months[month - 1];
  }
}
