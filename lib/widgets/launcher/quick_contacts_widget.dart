import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';

/// QuickContactsWidget — Favorite contacts with one-tap call/message.
///
/// Shows 4 favorite contacts as glass circle avatars with action popup.
class QuickContactsWidget extends StatefulWidget {
  const QuickContactsWidget({super.key});

  @override
  State<QuickContactsWidget> createState() => _QuickContactsWidgetState();
}

class _QuickContactsWidgetState extends State<QuickContactsWidget> {
  final List<_ContactEntry> _contacts = [];

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    try {
      // Try to get contacts from the bridge (use wildcard)
      final contacts = await AndroidBridge.instance.lookupContact('*');
      if (mounted && contacts.isNotEmpty) {
        setState(() {
          _contacts.addAll(contacts.take(4).map((c) => _ContactEntry(
            name: c.name,
            phone: c.phone,
          )));
        });
        return;
      }
    } catch (_) {}

    // Fallback: show placeholder contacts
    if (mounted) {
      setState(() {
        _contacts.addAll([
          _ContactEntry(name: 'Mom', phone: ''),
          _ContactEntry(name: 'Dad', phone: ''),
          _ContactEntry(name: 'Bestie', phone: ''),
          _ContactEntry(name: 'Work', phone: ''),
        ]);
      });
    }
  }

  Color _avatarColor(String name) {
    final colors = [
      const Color(0xFFFF2D6F),
      const Color(0xFF8B5CF6),
      const Color(0xFF06B6D4),
      const Color(0xFFF59E0B),
      const Color(0xFF00E676),
      const Color(0xFFE11D48),
    ];
    return colors[name.hashCode.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.05),
            Colors.white.withValues(alpha: 0.02),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE11D48).withValues(alpha: 0.1),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE11D48).withValues(alpha: 0.04),
            blurRadius: 12,
            spreadRadius: -4,
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 10,
            spreadRadius: -4,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFFE11D48).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  Icons.people_rounded,
                  color: const Color(0xFFE11D48).withValues(alpha: 0.8),
                  size: 13,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'CONTACTS',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_contacts.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No contacts yet',
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.25),
                    fontSize: 12,
                  ),
                ),
              ),
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: _contacts.take(4).map((contact) {
                final color = _avatarColor(contact.name);
                return GestureDetector(
                  onTap: () => _showContactActions(contact),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Avatar with glow
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              color.withValues(alpha: 0.2),
                              color.withValues(alpha: 0.08),
                            ],
                          ),
                          border: Border.all(
                            color: color.withValues(alpha: 0.2),
                            width: 1,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: 0.12),
                              blurRadius: 12,
                              spreadRadius: -2,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            contact.name.isNotEmpty
                                ? contact.name[0].toUpperCase()
                                : '?',
                            style: GoogleFonts.outfit(
                              color: color,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        contact.name.length > 8
                            ? '${contact.name.substring(0, 8)}…'
                            : contact.name,
                        style: GoogleFonts.outfit(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 10,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  void _showContactActions(_ContactEntry contact) {
    HapticFeedback.mediumImpact();
    final color = _avatarColor(contact.name);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF1A1025).withValues(alpha: 0.95),
              const Color(0xFF0A0012).withValues(alpha: 0.98),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: color.withValues(alpha: 0.15),
            width: 0.5,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              // Contact header
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      color.withValues(alpha: 0.2),
                      color.withValues(alpha: 0.08),
                    ],
                  ),
                  border: Border.all(
                    color: color.withValues(alpha: 0.2),
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    contact.name[0].toUpperCase(),
                    style: GoogleFonts.outfit(
                      color: color,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                contact.name,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (contact.phone.isNotEmpty)
                Text(
                  contact.phone,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 12,
                  ),
                ),
              const SizedBox(height: 16),
              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _actionButton(
                    icon: Icons.phone_rounded,
                    label: 'Call',
                    color: const Color(0xFF00E676),
                    onTap: () {
                      Navigator.pop(context);
                      if (contact.phone.isNotEmpty) {
                        AndroidBridge.instance.makeCall(contact.phone);
                      }
                    },
                  ),
                  _actionButton(
                    icon: Icons.chat_rounded,
                    label: 'Message',
                    color: const Color(0xFF06B6D4),
                    onTap: () {
                      Navigator.pop(context);
                      if (contact.phone.isNotEmpty) {
                        AndroidBridge.instance.sendSms(
                          number: contact.phone,
                          body: '',
                        );
                      }
                    },
                  ),
                  _actionButton(
                    icon: Icons.info_outline_rounded,
                    label: 'Info',
                    color: const Color(0xFF8B5CF6),
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: color.withValues(alpha: 0.2),
                width: 0.8,
              ),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactEntry {
  final String name;
  final String phone;
  _ContactEntry({required this.name, required this.phone});
}
