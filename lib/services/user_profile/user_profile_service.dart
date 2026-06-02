import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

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
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      // Try Firestore — if it has data, overwrite local and re-cache
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('profile')
          .doc('info')
          .get();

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
    } catch (e) {
      debugPrint('UserProfileService.load error: $e');
    }
  }

  /// Save profile to Firestore and locally.
  Future<void> save() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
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
      await _saveLocal();
    } catch (e) {
      debugPrint('UserProfileService.save error: $e');
      await _saveLocal();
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
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_profile_name', _name);
    await prefs.setString('user_profile_gender', _gender);
    await prefs.setString('user_profile_dob', _dob?.toIso8601String() ?? '');
    await prefs.setString('user_profile_location', _location);
    await prefs.setString('user_profile_email', _email);
    await prefs.setString('user_profile_bio', _bio);
    await prefs.setString('user_profile_avatar', _avatarUrl);
  }

  Future<void> _loadLocal() async {
    final prefs = await SharedPreferences.getInstance();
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
    final prefs = await SharedPreferences.getInstance();
    // Already completed via flag
    if (prefs.getBool('profile_setup_complete') == true) return true;
    // Already loaded with a name (from Firestore or local cache)
    if (_name.isNotEmpty) {
      await markSetupComplete();
      return true;
    }
    // Check Firestore for existing profile OR chat history (existing users)
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // 1. Check if profile doc exists with a name
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('profile')
            .doc('info')
            .get();
        if (doc.exists) {
          final data = doc.data();
          if (data != null && (data['name']?.toString() ?? '').isNotEmpty) {
            _name = data['name']?.toString() ?? '';
            _gender = data['gender']?.toString() ?? '';
            _location = data['location']?.toString() ?? '';
            _email = data['email']?.toString() ?? '';
            _bio = data['bio']?.toString() ?? '';
            _avatarUrl = data['avatarUrl']?.toString() ?? '';
            final dobStr = data['dob']?.toString();
            if (dobStr != null && dobStr.isNotEmpty) {
              _dob = DateTime.tryParse(dobStr);
            }
            await _saveLocal();
            await markSetupComplete();
            return true;
          }
          // Profile doc exists but no name — still an existing user, skip setup
          await markSetupComplete();
          return true;
        }
        // 2. Check if user has chat history (top-level 'chats' collection)
        final chatDoc = await FirebaseFirestore.instance
            .collection('chats')
            .doc(user.uid)
            .get();
        if (chatDoc.exists) {
          await _saveLocal();
          await markSetupComplete();
          return true;
        }
        // 3. Check if user has settings saved (another sign of existing user)
        final settingsDoc = await FirebaseFirestore.instance
            .collection('settings')
            .doc(user.uid)
            .get();
        if (settingsDoc.exists) {
          await markSetupComplete();
          return true;
        }
        // 4. Check if user has vault data
        final vaultDoc = await FirebaseFirestore.instance
            .collection('vault')
            .doc(user.uid)
            .get();
        if (vaultDoc.exists) {
          await markSetupComplete();
          return true;
        }
      }
    } catch (e) {
      debugPrint('UserProfileService.isSetupComplete error: $e');
      // On error, assume existing user to avoid blocking them
      await markSetupComplete();
      return true;
    }
    return false;
  }

  Future<void> markSetupComplete() async {
    final prefs = await SharedPreferences.getInstance();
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
    if (_email.isNotEmpty) parts.add('Email: $_email');
    if (parts.isEmpty) return '';
    return 'User Details (${parts.join(', ')}).';
  }

  String _monthName(int month) {
    const months = ['January','February','March','April','May','June',
      'July','August','September','October','November','December'];
    return months[month - 1];
  }
}
