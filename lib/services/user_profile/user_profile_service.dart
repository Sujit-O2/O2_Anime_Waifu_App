import 'package:anime_waifu/core/cache/prefs_cache.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Three-way answer to "has this account finished profile setup?".
///
/// [unknown] exists so an unreachable Firestore is never mistaken for a yes —
/// the app must ask for a profile rather than silently skipping onboarding.
enum ProfileSetupStatus {
  /// Positively identified as complete (flag for this account, or a real
  /// profile found locally/remotely).
  complete,

  /// Positively identified as never completed.
  incomplete,

  /// Nothing conclusive: no local signal and the remote check failed.
  unknown,
}

/// User profile data stored in Firestore and cached locally.
/// Populated on first login via ProfileSetupPage, editable via ProfilePage.
class UserProfileService {
  static final UserProfileService instance = UserProfileService._();
  UserProfileService._();

  /// Wizard-completion marker. Device-scoped (survives logout) but scoped to
  /// one account by [_setupOwnerKey].
  static const String _setupCompleteKey = 'profile_setup_complete';

  /// The account [_setupCompleteKey] was earned by.
  static const String _setupOwnerKey = 'profile_setup_owner_uid';

  String _name = '';
  String _username = '';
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
  String get username => _username;
  String get gender => _gender;
  DateTime? get dob => _dob;
  int get age {
    final birthDate = _dob;
    if (birthDate == null) return 0;
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month ||
        (now.month == birthDate.month && now.day < birthDate.day)) {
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

  /// Name the assistant should use when speaking on the owner's behalf.
  ///
  /// Falls back to username and then the signed-in Firebase display name so a
  /// call arriving before [load] finishes does not degrade to "the phone owner".
  String get assistantOwnerName {
    final savedName = _name.trim();
    if (savedName.isNotEmpty) return savedName;
    final savedUsername = _username.trim();
    if (savedUsername.isNotEmpty) return savedUsername;
    try {
      return FirebaseAuth.instance.currentUser?.displayName?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  String get assistantOwnerGender => _gender.trim();

  String get assistantOwnerEmail {
    final savedEmail = _email.trim();
    if (savedEmail.isNotEmpty) return savedEmail;
    try {
      return FirebaseAuth.instance.currentUser?.email?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }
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
          _username = data['username']?.toString() ?? _username;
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
        AppLogger.debug('Auto', 'UserProfileService.load Firestore error: $e');
      }
    } catch (e) {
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
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .collection('profile')
            .doc('info')
            .set({
              'name': _name,
              'username': _username,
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
    } catch (e) {
      AppLogger.debug('Auto', 'UserProfileService.save error: $e');
    }
  }

  /// Update specific fields and save.
  Future<void> flush() async {
    _syncTimer?.cancel();
    await _syncToFirestore();
  }

  Future<void> update({
    String? name,
    String? username,
    String? gender,
    DateTime? dob,
    String? location,
    String? email,
    String? bio,
    String? avatarUrl,
  }) async {
    if (name != null) _name = name;
    if (username != null) _username = username;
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
    await prefs.setString('user_profile_username', _username);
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
    _username = prefs.getString('user_profile_username') ?? '';
    _gender = prefs.getString('user_profile_gender') ?? '';
    final dobStr = prefs.getString('user_profile_dob') ?? '';
    if (dobStr.isNotEmpty) _dob = DateTime.tryParse(dobStr);
    _location = prefs.getString('user_profile_location') ?? '';
    _email = prefs.getString('user_profile_email') ?? '';
    _bio = prefs.getString('user_profile_bio') ?? '';
    _avatarUrl = prefs.getString('user_profile_avatar') ?? '';
  }

  /// Check if profile setup has been completed.
  ///
  /// Fails CLOSED (APP-005). The previous version treated "any non-empty name"
  /// as proof of setup and called [markSetupComplete] on every Firestore
  /// timeout / permission error, so a flaky network teleported the user past
  /// onboarding permanently. Resolution order is local-first, remote only as a
  /// fallback, and an undeterminable remote leaves the local answer in place
  /// instead of upgrading it to "complete".
  Future<bool> isSetupComplete() async {
    final status = await resolveSetupStatus();
    return status == ProfileSetupStatus.complete;
  }

  /// Full three-way resolution of the profile-setup state.
  ///
  /// `unknown` is returned when the remote read fails *and* there is no local
  /// evidence either. Callers must treat it as "not complete" — the wizard is
  /// cheap to re-run, skipping it silently is not recoverable.
  Future<ProfileSetupStatus> resolveSetupStatus() async {
    final prefs = PrefsCache.instance;

    if (prefs.getBool(_setupCompleteKey) == true) {
      final owner = _setupOwnerUid;
      if (owner == null) {
        // Legacy install written before the owner stamp existed — trust it
        // once and backfill the stamp so the next logout can scope it.
        AppLogger.debug(
          'Profile',
          'isSetupComplete: legacy flag without owner stamp — backfilling',
        );
        await markSetupComplete();
        return ProfileSetupStatus.complete;
      }
      if (owner == _currentUid()) return ProfileSetupStatus.complete;
      AppLogger.debug(
        'Profile',
        'isSetupComplete: setup flag belongs to another account — '
            'treating this account as not set up',
      );
      return ProfileSetupStatus.incomplete;
    }

    // Local mirror first: the prefs copy of the profile is written only by
    // save()/load(), so a non-blank name there is real evidence. The mirror is
    // read rather than the in-memory copy because logout wipes the mirror — an
    // in-memory name left over from the previous session must never be evidence.
    final cachedName = prefs.getString('user_profile_name') ?? '';
    if (cachedName.trim().isNotEmpty) {
      _name = cachedName;
      await markSetupComplete();
      return ProfileSetupStatus.complete;
    }

    final uid = _currentUid();
    if (uid == null) {
      return ProfileSetupStatus.incomplete;
    }

    // Existing releases stored this record under users/{uid}/profile/info;
    // newer profile migration code also wrote profiles/{uid}. Check both so
    // an upgrade or a second device does not mistake an old account for a
    // first-time user and show the setup form again.
    DocumentSnapshot<Map<String, dynamic>>? doc;
    Object? readError;
    for (final reference in <DocumentReference<Map<String, dynamic>>>[
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('profile')
          .doc('info'),
      FirebaseFirestore.instance.collection('profiles').doc(uid),
    ]) {
      try {
        final candidate = await reference.get().timeout(
          const Duration(seconds: 5),
        );
        if (candidate.exists) {
          doc = candidate;
          break;
        }
      } catch (error) {
        readError = error;
      }
    }
    if (doc == null && readError != null) {
      AppLogger.warn(
        'Profile',
        'isSetupComplete: remote check failed for $uid — no local profile to '
            'fall back on, leaving setup unfinished: $readError',
        readError,
      );
      return ProfileSetupStatus.unknown;
    }

    if (doc == null || !doc.exists) return ProfileSetupStatus.incomplete;
    final docData = doc.data();
    if (docData == null) return ProfileSetupStatus.incomplete;

    final remoteName = docData['name']?.toString() ?? '';
    _name = remoteName;
    _gender = docData['gender']?.toString() ?? '';
    _location = docData['location']?.toString() ?? '';
    _email = docData['email']?.toString() ?? '';
    _bio = docData['bio']?.toString() ?? '';
    _avatarUrl = docData['avatarUrl']?.toString() ?? '';
    final dobStr = docData['dob']?.toString();
    if (dobStr != null && dobStr.isNotEmpty) {
      _dob = DateTime.tryParse(dobStr);
    }
    if (remoteName.trim().isEmpty) return ProfileSetupStatus.incomplete;
    await _saveLocal();
    await markSetupComplete();
    return ProfileSetupStatus.complete;
  }

  /// Records that the wizard finished. The owner stamp scopes the boolean to
  /// one account so it can be preserved across a logout without letting the
  /// next account skip setup (see `UserDataWipeService.deviceScopedKeys`).
  Future<void> markSetupComplete() async {
    final prefs = PrefsCache.instance;
    await prefs.setBool(_setupCompleteKey, true);
    final uid = _currentUid();
    if (uid != null && _setupOwnerUid != uid) {
      await prefs.setString(_setupOwnerKey, uid);
    }
  }

  /// Clears the local setup markers. Used when the profile is deliberately
  /// reset so the wizard runs again for the current account.
  Future<void> resetSetupComplete() async {
    final prefs = PrefsCache.instance;
    await prefs.remove(_setupCompleteKey);
    await prefs.remove(_setupOwnerKey);
  }

  String? get _setupOwnerUid {
    try {
      final raw = PrefsCache.instance.getString(_setupOwnerKey);
      if (raw == null || raw.isEmpty) return null;
      return raw;
    } catch (e, st) {
      AppLogger.warn('Profile', 'Caught: $e', e, st);
      return null;
    }
  }

  String? _currentUid() {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (e, st) {
      AppLogger.warn('Profile', 'Caught: $e', e, st);
      return null;
    }
  }

  /// Build the user info block for the AI system prompt.
  String buildSystemPromptBlock() {
    final parts = <String>[];
    if (_name.isNotEmpty) parts.add('Name: $_name');
    if (_gender.isNotEmpty) parts.add('Gender: $_gender');
    final birthDate = _dob;
    if (birthDate != null) {
      parts.add('Born: ${birthDate.day} ${_monthName(birthDate.month)} ${birthDate.year}');
    }
    if (_location.isNotEmpty) parts.add('Location: $_location');
    if (parts.isEmpty) return '';
    return 'User Details (${parts.join(', ')}).';
  }

  String _monthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return months[month - 1];
  }
}
