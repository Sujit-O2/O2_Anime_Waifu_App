import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:anime_waifu/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show kDebugMode;

class ContactsLookupService {
  /// Requests contacts permission and returns true if granted.
  static Future<bool> _requestPermission() async {
    try {
      final status =
          await FlutterContacts.permissions.request(PermissionType.read);
      return status == PermissionStatus.granted ||
          status == PermissionStatus.limited;
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[Contacts] permission error: $e');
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

  /// Ranks contacts by match quality: exact > word-exact > starts-with > contains.
  static List<Contact> _rank(List<Contact> contacts, String q) {
    final exact = contacts
        .where((c) => (c.displayName ?? '').toLowerCase().trim() == q);
    final exactWord = contacts.where((c) {
      final d = (c.displayName ?? '').toLowerCase().trim();
      if (d == q) return false;
      return d.split(RegExp(r'\s+')).contains(q);
    });
    final startsWith = contacts.where((c) {
      final d = (c.displayName ?? '').toLowerCase().trim();
      return d.startsWith(q) &&
          d != q &&
          !d.split(RegExp(r'\s+')).contains(q);
    });
    final contains = contacts.where((c) {
      final d = (c.displayName ?? '').toLowerCase().trim();
      return d.contains(q) &&
          !d.startsWith(q) &&
          !d.split(RegExp(r'\s+')).contains(q);
    });
    return [...exact, ...exactWord, ...startsWith, ...contains];
  }

  /// Searches device contacts by name (case-insensitive) and returns the best
  /// match ranked: exact → starts-with → contains.
  static Future<String> findContact(String query) async {
    try {
      final granted = await _requestPermission();
      if (!granted) {
        return "I don't have permission to access your contacts. Please grant Contacts permission in Settings.";
      }

      final contacts = await _fetchContacts();
      final q = query.toLowerCase().trim();
      final ranked = _rank(contacts, q);

      if (ranked.isEmpty) {
        return "I couldn't find anyone named '$query' in your contacts, darling!";
      }

      final contact = ranked.first;
      final phones =
          contact.phones.map((p) => p.normalizedNumber ?? p.number).join(', ');
      final emails = contact.emails.map((e) => e.address).join(', ');

      final parts = <String>[contact.displayName ?? contact.name?.first ?? query];
      if (phones.isNotEmpty) parts.add('📞 $phones');
      if (emails.isNotEmpty) parts.add('📧 $emails');

      return parts.join('\n');
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[Contacts] findContact error: $e');
      return 'Something went wrong looking up contacts, sorry!';
    }
  }

  /// Resolves a contact name to its best phone number (case-insensitive,
  /// ranked: exact → starts-with → contains). Returns null if not found.
  static Future<String?> resolvePhoneNumber(String query) async {
    try {
      final granted = await _requestPermission();
      if (!granted) return null;

      final contacts = await _fetchContacts();
      final q = query.toLowerCase().trim();
      final ranked = _rank(contacts, q);
      if (ranked.isEmpty) return null;

      final phone = ranked.first.phones.firstOrNull;
      if (phone == null) return null;
      final raw = phone.normalizedNumber ?? phone.number;
      return raw.replaceAll(RegExp(r'\s'), '');
    } catch (e) {
      if (kDebugMode) AppLogger.debug('Auto', '[Contacts] resolvePhone error: $e');
      return null;
    }
  }
}
