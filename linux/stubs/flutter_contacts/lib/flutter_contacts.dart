class FlutterContacts {
  static Future<List<Contact>> getContacts({bool withProperties = false, bool withThumbnail = false, bool photoHighRes = true, bool sort = true, List<ContactSortKey>? sortKey, List<ContactProperty>? properties}) async => [];
  static Future<Contact?> getContact(String id, {bool withProperties = false, bool withThumbnail = false, bool photoHighRes = true}) async => null;
  static Future<Contact> insertContact(Contact contact, {bool withThumbnail = false, bool photoHighRes = true}) async => contact;
  static Future<bool> updateContact(Contact contact, {bool withThumbnail = false, bool photoHighRes = true}) async => true;
  static Future<bool> deleteContact(String id) async => true;
  static Future<List<Contact>> getAll({bool withProperties = false, bool withThumbnail = false, bool photoHighRes = true, Set<ContactProperty>? properties}) async => [];
  static final ContactPermissions permissions = ContactPermissions();
}
class ContactPermissions {
  Future<PermissionStatus> request(dynamic typeOrArgs, {bool? readOnly}) async => PermissionStatus.granted;
}
class Contact {
  final String id;
  final String? displayName;
  final List<Phone>? phones;
  final List<Email>? emails;
  final Name? name;
  final String? thumbnail;
  const Contact({required this.id, this.displayName, this.phones, this.emails, this.name, this.thumbnail});
}
class Phone { final String number; final String? normalizedNumber; final PhoneLabel? label; const Phone({required this.number, this.normalizedNumber, this.label}); }
class Email { final String address; final EmailLabel? label; const Email({required this.address, this.label}); }
class Name { final String? first; final String? last; const Name({this.first, this.last}); }
enum ContactSortKey { firstName, lastName, displayName }
enum ContactProperty { name, phone, email, address, organization, birthday, website, socialProfiles, note }
enum PhoneLabel { mobile, work, home, fax, main, other }
enum EmailLabel { work, home, mobile, main, other }
enum PermissionStatus { granted, denied, limited, unknown }
enum PermissionType { read, write }
