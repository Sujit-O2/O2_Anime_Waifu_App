import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class FavoriteContacts extends StatefulWidget {
  final Function(String phoneNumber)? onCall;
  final Function(String phoneNumber)? onMessage;

  const FavoriteContacts({
    super.key,
    this.onCall,
    this.onMessage,
  });

  @override
  State<FavoriteContacts> createState() => _FavoriteContactsState();
}

class _FavoriteContactsState extends State<FavoriteContacts> {
  List<String> _contacts = [];
  bool _isLoading = true;

  static const _sampleContacts = [
    'Mom', 'Dad', 'Best Friend', 'Partner',
    'Work', 'Sister', 'Brother', 'Home',
  ];

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    // Use sample contacts since device_apps doesn't provide contacts
    // In production, use a dedicated contacts package
    if (mounted) {
      setState(() {
        _contacts = _sampleContacts;
        _isLoading = false;
      });
    }
  }

  String _initials(String name) {
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length.clamp(0, 2)).toUpperCase();
  }

  Color _avatarColor(int index) {
    const colors = [
      Color(0xFFFF0057),
      Color(0xFF00D1FF),
      Color(0xFFAA00FF),
      Color(0xFF4CAF50),
      Color(0xFFFF9800),
      Color(0xFFE91E63),
      Color(0xFF2196F3),
      Color(0xFF9C27B0),
    ];
    return colors[index % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _contacts.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.people_rounded,
                color: Colors.white.withValues(alpha: 0.3),
                size: 14,
              ),
              const SizedBox(width: 6),
              Text(
                'FAVORITES',
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.3),
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 80,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _contacts.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (context, i) {
                final contact = _contacts[i];
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                  },
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    _showContactActions(contact);
                  },
                  child: SizedBox(
                    width: 56,
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _avatarColor(i).withValues(alpha: 0.15),
                            border: Border.all(
                              color: _avatarColor(i).withValues(alpha: 0.25),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              _initials(contact),
                              style: GoogleFonts.outfit(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: _avatarColor(i),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          contact.split(' ').first,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            color: Colors.white.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showContactActions(String contact) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF120020),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: Colors.white.withValues(alpha: 0.2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                contact,
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
            const Divider(color: Colors.white10, height: 1),
            ListTile(
              leading: const Icon(Icons.phone_rounded, color: Color(0xFF4CAF50)),
              title: Text('Call', style: GoogleFonts.outfit(color: Colors.white)),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.message_rounded, color: Color(0xFF00D1FF)),
              title: Text('Message', style: GoogleFonts.outfit(color: Colors.white)),
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
