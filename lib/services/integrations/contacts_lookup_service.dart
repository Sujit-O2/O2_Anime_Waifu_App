import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

/// Reads the device address book to resolve a spoken/typed name to a contact.
///
/// Every failure path is logged (never swallowed) and degrades to a `null`
/// result or a graceful message so callers never have to handle exceptions.
class ContactsLookupService {
  ContactsLookupService._();

  /// Static-only utility: instances are never created.
  static final RegExp _whitespaceRun = RegExp(r'\s+');
  static final RegExp _anyWhitespace = RegExp(r'\s');

  /// Requests contacts permission and returns true if granted.
  static Future<bool> _requestPermission() async {
    try {
      final PermissionStatus status = await FlutterContacts.permissions.request(
        PermissionType.read,
      );
      return status == PermissionStatus.granted ||
          status == PermissionStatus.limited;
    } catch (e, st) {
      AppLogger.error('Contacts', 'permission request failed', e, st);
      return false;
    }
  }

  /// Fetches all contacts with name, phone, and email.
  static Future<List<Contact>> _fetchContacts() async {
    return FlutterContacts.getAll(
      properties: {
        ContactProperty.name,
        ContactProperty.phone,
        ContactProperty.email,
      },
    );
  }

  /// Normalized, whitespace-collapsed display name used for matching.
  static String _normalizedName(Contact contact) =>
      (contact.displayName ?? '').toLowerCase().trim();

  /// Ranks contacts by match quality:
  /// exact > word-exact > starts-with > contains.
  static List<Contact> _rank(List<Contact> contacts, String q) {
    if (q.isEmpty) return const <Contact>[];

    final Iterable<Contact> exact = contacts
        .where((Contact c) => _normalizedName(c) == q)
        .toList(growable: false);
    final Iterable<Contact> exactWord = contacts
        .where((Contact c) {
          final String d = _normalizedName(c);
          if (d == q) return false;
          return d.split(_whitespaceRun).contains(q);
        })
        .toList(growable: false);
    final Iterable<Contact> startsWith = contacts
        .where((Contact c) {
          final String d = _normalizedName(c);
          return d.startsWith(q) &&
              d != q &&
              !d.split(_whitespaceRun).contains(q);
        })
        .toList(growable: false);
    final Iterable<Contact> contains = contacts
        .where((Contact c) {
          final String d = _normalizedName(c);
          return d.contains(q) &&
              !d.startsWith(q) &&
              !d.split(_whitespaceRun).contains(q);
        })
        .toList(growable: false);

    return <Contact>[...exact, ...exactWord, ...startsWith, ...contains];
  }

  /// Searches device contacts by name (case-insensitive) and returns the best
  /// match ranked: exact → word-exact → starts-with → contains.
  static Future<String> findContact(String query) async {
    try {
      final bool granted = await _requestPermission();
      if (!granted) {
        return "I don't have permission to access your contacts. Please grant Contacts permission in Settings.";
      }

      final List<Contact> contacts = await _fetchContacts();
      final String q = query.toLowerCase().trim();
      final List<Contact> ranked = _rank(contacts, q);

      if (ranked.isEmpty) {
        return "I couldn't find anyone named '$query' in your contacts, darling!";
      }

      final Contact contact = ranked.first;
      final String phones = contact.phones
          .map((Phone p) => p.normalizedNumber ?? p.number)
          .where((String p) => p.trim().isNotEmpty)
          .join(', ');
      final String emails = contact.emails
          .map((Email e) => e.address)
          .where((String e) => e.trim().isNotEmpty)
          .join(', ');

      final List<String> parts = <String>[
        contact.displayName ?? contact.name?.first ?? query,
      ];
      if (phones.isNotEmpty) parts.add('📞 $phones');
      if (emails.isNotEmpty) parts.add('📧 $emails');

      return parts.join('\n');
    } catch (e, st) {
      AppLogger.error('Contacts', 'findContact failed for "$query"', e, st);
      return 'Something went wrong looking up contacts, sorry!';
    }
  }

  /// Resolves a contact name to its best phone number (case-insensitive,
  /// ranked: exact → word-exact → starts-with → contains).
  /// Returns null if not found.
  static Future<String?> resolvePhoneNumber(String query) async {
    try {
      final bool granted = await _requestPermission();
      if (!granted) return null;

      final List<Contact> contacts = await _fetchContacts();
      final String q = query.toLowerCase().trim();
      final List<Contact> ranked = _rank(contacts, q);
      if (ranked.isEmpty) return null;

      final Phone? phone = ranked.first.phones.firstOrNull;
      if (phone == null) return null;
      final String raw = (phone.normalizedNumber ?? phone.number)
          .replaceAll(_anyWhitespace, '')
          .trim();
      return raw.isEmpty ? null : raw;
    } catch (e, st) {
      AppLogger.error(
        'Contacts',
        'resolvePhoneNumber failed for "$query"',
        e,
        st,
      );
      return null;
    }
  }
}
