import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

class FriendsPage extends StatefulWidget {
  const FriendsPage({super.key});

  @override
  State<FriendsPage> createState() => _FriendsPageState();
}

class _FriendsPageState extends State<FriendsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  List<Map<String, dynamic>> _friends = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _requests = <Map<String, dynamic>>[];
  bool _loading = true;
  final String _myUid = FirebaseAuth.instance.currentUser?.uid ?? '';
  final User? _user = FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
    _load();
    _publishSelf();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _publishSelf() async {
    final user = _user;
    if (user == null) {
      return;
    }
    try {
      final aff = AffectionService.instance;
      final rawName = user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : 'Darling';
      final rawPhotoUrl = user.photoURL ?? '';
      await FirebaseFirestore.instance
          .collection('public_profiles')
          .doc(_myUid)
          .set({
            'name': rawName.length > 100 ? rawName.substring(0, 100) : rawName,
            'photoUrl': rawPhotoUrl.length > 2000
                ? rawPhotoUrl.substring(0, 2000)
                : rawPhotoUrl,
            'xp': aff.points.clamp(0, 1000000000).toInt(),
            'level': aff.levelName.length > 100
                ? aff.levelName.substring(0, 100)
                : aff.levelName,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (e, st) {
      AppLogger.error('FriendsPage._publishSelf', '', e, st);
    }
  }

  Future<void> _load() async {
    if (_user == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      _friends = <Map<String, dynamic>>[];
      _requests = <Map<String, dynamic>>[];
      final requestSnap = await FirebaseFirestore.instance
          .collection('friend_requests')
          .where('participants', arrayContains: _myUid)
          .get();
      final friendIds = <String>{};
      final incomingIds = <String>{};
      for (final doc in requestSnap.docs) {
        final data = doc.data();
        final senderUid = data['senderUid']?.toString() ?? '';
        final recipientUid = data['recipientUid']?.toString() ?? '';
        if (data['status'] == 'accepted') {
          final friendUid = senderUid == _myUid ? recipientUid : senderUid;
          if (friendUid.isNotEmpty) friendIds.add(friendUid);
        } else if (data['status'] == 'pending' && recipientUid == _myUid) {
          if (senderUid.isNotEmpty) incomingIds.add(senderUid);
        }
      }

      Future<List<Map<String, dynamic>>> loadProfiles(Set<String> ids) async {
        if (ids.isEmpty) return <Map<String, dynamic>>[];
        final docs = await Future.wait(
          ids.map(
            (id) => FirebaseFirestore.instance
                .collection('public_profiles')
                .doc(id)
                .get(),
          ),
        );
        return docs
            .where((doc) => doc.exists)
            .map((doc) => <String, dynamic>{...?doc.data(), 'uid': doc.id})
            .toList();
      }

      _friends = await loadProfiles(friendIds);
      _requests = await loadProfiles(incomingIds);
    } catch (e, st) {
      AppLogger.error('FriendsPage._load', '', e, st);
    }
    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _refresh() => _load();

  Future<void> _addFriendByCode(String friendCode) async {
    final targetUid = friendCode.trim();
    if (targetUid.isEmpty || targetUid == _myUid) {
      return;
    }
    HapticGate.run(HapticFeedback.lightImpact);
    try {
      final profiles = FirebaseFirestore.instance.collection('public_profiles');
      final targetProfile = await profiles.doc(targetUid).get();
      if (!targetProfile.exists) {
        _snack('Friend code not found. Ask them to share their code again.');
        return;
      }
      final requestRef = FirebaseFirestore.instance
          .collection('friend_requests')
          .doc('${_myUid}_$targetUid');
      final existing = await requestRef.get();
      if (existing.exists) {
        _snack('You already sent this friend request.');
        return;
      }
      await requestRef.set({
        'senderUid': _myUid,
        'recipientUid': targetUid,
        'participants': [_myUid, targetUid],
        'status': 'pending',
        'requestedAt': FieldValue.serverTimestamp(),
      });
      await _load();
      if (mounted) {
        showSuccessSnackbar(
          context,
          'Friend request sent.',
        ); // TODO(i18n): Friend request sent
      }
    } catch (e, st) {
      AppLogger.error('FriendsPage._addFriendByCode', '', e, st);
      _snack('Error: $e');
    }
  }

  Future<void> _acceptRequest(String uid) async {
    HapticGate.run(HapticFeedback.mediumImpact);
    try {
      await FirebaseFirestore.instance
          .collection('friend_requests')
          .doc('${uid}_$_myUid')
          .update({
            'status': 'accepted',
            'respondedAt': FieldValue.serverTimestamp(),
          });
      await _load();
      if (mounted) {
        showSuccessSnackbar(
          context,
          'Friend added.',
        ); // TODO(i18n): Friend added
      }
    } catch (e, st) {
      AppLogger.error('FriendsPage._acceptRequest', '', e, st);
      _snack('Error: $e');
    }
  }

  void _showAddFriendDialog() {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: V2Theme.surfaceLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Add Friend',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Enter their friend code',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.54),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.text,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Paste friend code',
                hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.38),
                ),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.06),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: Colors.white.withValues(alpha: 0.24),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: V2Theme.primaryColor),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.38),
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _addFriendByCode(ctrl.text);
            },
            child: Text(
              'Send Request',
              style: GoogleFonts.outfit(
                color: V2Theme.primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    ).then((_) {
      ctrl.dispose();
    });
  }

  void _shareMyCode() {
    Clipboard.setData(ClipboardData(text: _myUid));
    showSuccessSnackbar(context, 'Friend code copied.');
  }

  void _snack(String msg) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.outfit()),
        backgroundColor: V2Theme.primaryColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FeaturePageV2(
      title: 'FRIENDS',
      subtitle: '${_friends.length} friends • ${_requests.length} requests',
      onBack: () => Navigator.pop(context),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.person_add_outlined,
            color: V2Theme.primaryColor,
          ),
          onPressed: _showAddFriendDialog,
        ),
        GestureDetector(
          onTap: _shareMyCode,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: V2Theme.primaryColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: V2Theme.primaryColor.withValues(alpha: 0.4),
              ),
            ),
            child: const Icon(
              Icons.share_outlined,
              color: V2Theme.primaryColor,
              size: 18,
            ),
          ),
        ),
      ],
      content: _loading
          ? const Center(
              child: CircularProgressIndicator(color: V2Theme.primaryColor),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                  child: Column(
                    children: [
                      GlassCard(
                        margin: EdgeInsets.zero,
                        glow: true,
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Social snapshot',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.7,
                                      ),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _friends.isEmpty
                                        ? 'Build your first circle'
                                        : '${_friends.length} friends connected',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _requests.isEmpty
                                        ? 'Share your friend code and start comparing progress with other players.'
                                        : 'You have ${_requests.length} pending requests waiting for a response.',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.60,
                                      ),
                                      fontSize: 12,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            ProgressRing(
                              progress: (_friends.length.clamp(0, 10)) / 10,
                              foreground: V2Theme.primaryColor,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.people_alt_rounded,
                                    color: V2Theme.primaryColor,
                                    size: 28,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${_friends.length}',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    'Friends',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white.withValues(
                                        alpha: 0.54,
                                      ),
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: StatCard(
                              title: 'Friends',
                              value: '${_friends.length}',
                              icon: Icons.people_alt_rounded,
                              color: V2Theme.primaryColor,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatCard(
                              title: 'Requests',
                              value: '${_requests.length}',
                              icon: Icons.mark_email_unread_outlined,
                              color: V2Theme.secondaryColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Inline TabBar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: TabBar(
                      controller: _tab,
                      indicator: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: V2Theme.primaryGradient,
                      ),
                      dividerColor: Colors.transparent,
                      labelColor: Colors.white,
                      unselectedLabelColor: Colors.white.withValues(
                        alpha: 0.38,
                      ),
                      labelStyle: GoogleFonts.outfit(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                      tabs: [
                        Tab(text: 'Friends (${_friends.length})'),
                        Tab(text: 'Requests (${_requests.length})'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(
                    controller: _tab,
                    children: [
                      RefreshIndicator(
                        onRefresh: _refresh,
                        color: V2Theme.primaryColor,
                        child: _buildFriendsTab(),
                      ),
                      RefreshIndicator(
                        onRefresh: _refresh,
                        color: V2Theme.primaryColor,
                        child: _buildRequestsTab(),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildFriendsTab() {
    if (_friends.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          EmptyState(
            icon: Icons.people_outline_rounded,
            title: 'No friends yet',
            subtitle:
                'Add friends to compare XP, streaks, and overall progress.',
            buttonText: 'Add Friend',
            onButtonPressed: _showAddFriendDialog,
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _friends.length,
      itemBuilder: (ctx, i) =>
          AnimatedEntry(index: i, child: _friendCard(_friends[i])),
    );
  }

  Widget _buildRequestsTab() {
    if (_requests.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 80),
          EmptyState(
            icon: Icons.mail_outline_rounded,
            title: 'No pending requests',
            subtitle:
                'Incoming friend requests will appear here when someone finds your account.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: _requests.length,
      itemBuilder: (ctx, i) {
        final request = _requests[i];
        return AnimatedEntry(
          index: i,
          child: GlassCard(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: V2Theme.primaryColor.withValues(alpha: 0.3),
                  child: Text(
                    (request['name'] as String? ?? 'D')[0].toUpperCase(),
                    style: GoogleFonts.outfit(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request['name']?.toString() ?? 'Darling',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      Text(
                        'Friend request',
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.38),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: () => _acceptRequest(request['uid'].toString()),
                  style: FilledButton.styleFrom(
                    backgroundColor: V2Theme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Accept'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _friendCard(Map<String, dynamic> friend) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: V2Theme.primaryColor.withValues(alpha: 0.3),
            child: Text(
              (friend['name'] as String? ?? 'D')[0].toUpperCase(),
              style: GoogleFonts.outfit(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  friend['name']?.toString() ?? 'Darling',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                Text(
                  friend['level']?.toString() ?? '',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.38),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${friend['xp'] ?? 0} XP',
            style: GoogleFonts.outfit(
              color: V2Theme.primaryColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
