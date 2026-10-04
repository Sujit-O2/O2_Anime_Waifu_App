import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:anime_waifu/core/providers/settings_provider.dart';
import 'package:anime_waifu/services/launcher/android_bridge.dart';
import 'package:anime_waifu/widgets/launcher/premium_glass_card.dart';
import 'package:anime_waifu/widgets/launcher/launcher_widget_spacing.dart';
import 'package:anime_waifu/config/launcher_colors.dart';
import 'package:anime_waifu/core/services/haptic_gate.dart';

/// QuickContactsWidget — User-managed favorite contacts with add/remove.
///
/// Contacts are persisted via SettingsProvider. Starts empty by default.
/// Tap an avatar for call/message actions. Long-press to remove.
class QuickContactsWidget extends StatefulWidget {
  const QuickContactsWidget({super.key});

  @override
  State<QuickContactsWidget> createState() => _QuickContactsWidgetState();
}

class _QuickContactsWidgetState extends State<QuickContactsWidget> {
  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, sp, _) {
        final contacts = sp.customQuickContacts;
        return PremiumGlassCard(
          accentColor: GlassAccents.pink,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: GlassCardHeader(
                      title: 'CONTACTS',
                      icon: Icons.people_rounded,
                      accentColor: GlassAccents.pink,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _showAddContactDialog(context, sp),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LauncherWidgetSpacing.small,
                        vertical: LauncherWidgetSpacing.tiny,
                      ),
                      decoration: BoxDecoration(
                        color: GlassAccents.pink.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(LauncherWidgetSpacing.radiusSmall),
                        border: Border.all(
                          color: GlassAccents.pink.withValues(alpha: 0.2),
                          width: 0.5,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add_rounded,
                              color: GlassAccents.pink.withValues(alpha: 0.8),
                              size: LauncherWidgetSpacing.iconSmall),
                          const SizedBox(width: LauncherWidgetSpacing.tiny),
                          Text(
                            'ADD',
                            style: GoogleFonts.outfit(
                              color: GlassAccents.pink.withValues(alpha: 0.8),
                              fontSize: LauncherWidgetSpacing.fontTiny,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: LauncherWidgetSpacing.headerSpacing),
              if (contacts.isEmpty)
                _buildEmptyState(context)
              else
                _buildContactsGrid(context, sp, contacts),
            ],
          ),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return GestureDetector(
      onTap: () => _showAddContactDialog(
        context,
        context.read<SettingsProvider>(),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: LauncherWidgetSpacing.large),
          child: Column(
            children: [
              Icon(
                Icons.person_add_outlined,
                color: Colors.white.withValues(alpha: 0.15),
                size: 28,
              ),
              const SizedBox(height: LauncherWidgetSpacing.small),
              Text(
                'No contacts yet',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.25),
                  fontSize: LauncherWidgetSpacing.fontBody,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: LauncherWidgetSpacing.tiny),
              Text(
                'Tap + to add your first contact',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.15),
                  fontSize: LauncherWidgetSpacing.fontSmall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactsGrid(
    BuildContext context,
    SettingsProvider sp,
    List<Map<String, dynamic>> contacts,
  ) {
    // Avatar size: iconContainerLarge + 12 = 48dp — matches date widget icon block
    const double avatarSize = LauncherWidgetSpacing.iconContainerLarge + 12;
    // Label width: avatar + a little breathing room
    const double labelWidth = avatarSize + 12;

    return Wrap(
      spacing: LauncherWidgetSpacing.medium,
      runSpacing: LauncherWidgetSpacing.medium,
      alignment: WrapAlignment.center,
      children: List.generate(contacts.length.clamp(0, 8), (i) {
        final contact = contacts[i];
        final name = contact['name'] as String? ?? '?';
        final phone = contact['phone'] as String? ?? '';
        final color = _avatarColor(name);
        return GestureDetector(
          onTap: () => _showContactActions(name, phone, color),
          onLongPress: () => _showRemoveDialog(context, sp, i, name),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: avatarSize,
                height: avatarSize,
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
                      blurRadius: LauncherWidgetSpacing.large - 4,
                      spreadRadius: -2,
                    ),
                  ],
                ),
                child: Center(
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: GoogleFonts.outfit(
                      color: color,
                      fontSize: LauncherWidgetSpacing.fontLarge + 4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: LauncherWidgetSpacing.small),
              SizedBox(
                width: labelWidth,
                child: Text(
                  name.length > 8 ? '${name.substring(0, 8)}…' : name,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: LauncherWidgetSpacing.fontSmall,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Color _avatarColor(String name) {
    final colors = [
      LauncherColors.accent,
      LauncherColors.secondary,
      LauncherColors.cyan,
      LauncherColors.gold,
      LauncherColors.green,
      const Color(0xFFE11D48),
    ];
    return colors[name.hashCode.abs() % colors.length];
  }

  // ── Add Contact Dialog ────────────────────────────────────────────────

  void _showAddContactDialog(BuildContext context, SettingsProvider sp) {
    HapticGate.run(HapticFeedback.lightImpact);
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                LauncherColors.surface.withValues(alpha: 0.98),
                const Color(0xFF0A0012).withValues(alpha: 1.0),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFFE11D48).withValues(alpha: 0.15),
              width: 0.5,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Add Contact',
                    style: GoogleFonts.outfit(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _styledField(
                    controller: nameCtrl,
                    hint: 'Name',
                    icon: Icons.person_outline_rounded,
                  ),
                  const SizedBox(height: 10),
                  _styledField(
                    controller: phoneCtrl,
                    hint: 'Phone (optional)',
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.08),
                              ),
                            ),
                            child: Center(
                              child: Text(
                                'Cancel',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.5),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            final name = nameCtrl.text.trim();
                            if (name.isEmpty) return;
                            final phone = phoneCtrl.text.trim();
                            sp.addQuickContact(name, phone);
                            HapticGate.run(HapticFeedback.mediumImpact);
                            Navigator.pop(ctx);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFFE11D48),
                                  Color(0xFFD81B60),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFE11D48).withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  spreadRadius: -2,
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                'Add Contact',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _styledField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: GoogleFonts.outfit(
        color: Colors.white.withValues(alpha: 0.9),
        fontSize: 14,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.outfit(
          color: Colors.white.withValues(alpha: 0.25),
          fontSize: 13,
        ),
        prefixIcon: Icon(icon, color: const Color(0xFFE11D48).withValues(alpha: 0.6), size: 18),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFE11D48),
            width: 1.2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
    );
  }

  // ── Remove Contact Dialog ─────────────────────────────────────────────

  void _showRemoveDialog(
    BuildContext context,
    SettingsProvider sp,
    int index,
    String name,
  ) {
    HapticGate.run(HapticFeedback.mediumImpact);
    final color = _avatarColor(name);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              LauncherColors.surface.withValues(alpha: 0.95),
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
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
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.redAccent.withValues(alpha: 0.12),
                  border: Border.all(
                    color: Colors.redAccent.withValues(alpha: 0.25),
                    width: 1,
                  ),
                ),
                child: Icon(
                  Icons.person_remove_outlined,
                  color: Colors.redAccent.withValues(alpha: 0.8),
                  size: 24,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Remove $name?',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'This contact will be removed from your launcher.',
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.35),
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => Navigator.pop(ctx),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.08),
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.outfit(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          sp.removeQuickContact(index);
                          HapticGate.run(HapticFeedback.mediumImpact);
                          Navigator.pop(ctx);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.redAccent.withValues(alpha: 0.25),
                              width: 0.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              'Remove',
                              style: GoogleFonts.outfit(
                                color: Colors.redAccent,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  // ── Contact Action Sheet (Call / Message) ─────────────────────────────

  void _showContactActions(String name, String phone, Color color) {
    HapticGate.run(HapticFeedback.mediumImpact);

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
              LauncherColors.surface.withValues(alpha: 0.95),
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
          child: Column(crossAxisAlignment: CrossAxisAlignment.center, mainAxisAlignment: MainAxisAlignment.center, 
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
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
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
                name,
                style: GoogleFonts.outfit(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (phone.isNotEmpty)
                Text(
                  phone,
                  style: GoogleFonts.outfit(
                    color: Colors.white.withValues(alpha: 0.4),
                    fontSize: 12,
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _actionButton(
                    icon: Icons.phone_rounded,
                    label: 'Call',
                    color: LauncherColors.green,
                    onTap: () {
                      Navigator.pop(context);
                      if (phone.isNotEmpty) {
                        // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.makeCall(phone);
                      }
                    },
                  ),
                  _actionButton(
                    icon: Icons.chat_rounded,
                    label: 'Message',
                    color: LauncherColors.cyan,
                    onTap: () {
                      Navigator.pop(context);
                      if (phone.isNotEmpty) {
                        // TODO(Architecture): Migrate AndroidBridge.instance to DI
AndroidBridge.instance.sendSms(
                          number: phone,
                          body: '',
                        );
                      }
                    },
                  ),
                  _actionButton(
                    icon: Icons.delete_outline_rounded,
                    label: 'Remove',
                    color: LauncherColors.accent,
                    onTap: () {
                      Navigator.pop(context);
                      final sp = context.read<SettingsProvider>();
                      final idx = sp.customQuickContacts.indexWhere(
                        (c) => c['name'] == name,
                      );
                      if (idx >= 0) {
                        _showRemoveDialog(context, sp, idx, name);
                      }
                    },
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
            width: LauncherWidgetSpacing.iconContainerLarge + 12,
            height: LauncherWidgetSpacing.iconContainerLarge + 12,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
              border: Border.all(
                color: color.withValues(alpha: 0.2),
                width: 0.8,
              ),
            ),
            child: Icon(icon, color: color, size: LauncherWidgetSpacing.iconLarge + 2),
          ),
          const SizedBox(height: LauncherWidgetSpacing.small - 2),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: LauncherWidgetSpacing.fontSmall,
            ),
          ),
        ],
      ),
    );
  }
}
