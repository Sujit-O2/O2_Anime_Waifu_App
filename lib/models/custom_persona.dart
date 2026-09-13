import 'dart:convert';

class CustomPersona {
  final String id;
  final String name;
  final String gender;
  final String relationship;
  final List<String> traits;
  final String backstory;
  final String? avatarPath;

  CustomPersona({
    required this.id,
    required this.name,
    required this.gender,
    required this.relationship,
    required this.traits,
    this.backstory = '',
    this.avatarPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'gender': gender,
      'relationship': relationship,
      'traits': traits,
      'backstory': backstory,
      'avatarPath': avatarPath,
    };
  }

  factory CustomPersona.fromMap(Map<String, dynamic> map) {
    return CustomPersona(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      gender: map['gender'] ?? '',
      relationship: map['relationship'] ?? '',
      traits: List<String>.from(map['traits'] ?? []),
      backstory: map['backstory'] ?? '',
      avatarPath: map['avatarPath'],
    );
  }

  String toJson() => json.encode(toMap());

  factory CustomPersona.fromJson(String source) => CustomPersona.fromMap(json.decode(source));
}
