import 'dart:convert';
import 'package:equatable/equatable.dart';

class CustomPersona extends Equatable {
  final String id;
  final String name;
  final String gender;
  final String relationship;
  final List<String> traits;
  final String backstory;
  final String? avatarPath;

  const CustomPersona({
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

  CustomPersona copyWith({
    String? id,
    String? name,
    String? gender,
    String? relationship,
    List<String>? traits,
    String? backstory,
    String? avatarPath,
  }) => CustomPersona(
    id: id ?? this.id,
    name: name ?? this.name,
    gender: gender ?? this.gender,
    relationship: relationship ?? this.relationship,
    traits: traits != null ? List<String>.unmodifiable(traits) : this.traits,
    backstory: backstory ?? this.backstory,
    avatarPath: avatarPath ?? this.avatarPath,
  );

  factory CustomPersona.fromMap(Map<String, dynamic> map) {
    return CustomPersona(
      id: (map['id'] ?? '').toString().trim(),
      name: (map['name'] ?? 'Custom Waifu').toString().trim(),
      gender: (map['gender'] ?? 'Female').toString().trim(),
      relationship: (map['relationship'] ?? 'Companion').toString().trim(),
      traits: List<String>.unmodifiable(
        (map['traits'] as List?)?.map((e) => e.toString()) ?? const [],
      ),
      backstory: (map['backstory'] ?? '').toString().trim(),
      avatarPath: map['avatarPath'] as String?,
    );
  }

  String toJson() => json.encode(toMap());

  factory CustomPersona.fromJson(String source) =>
      CustomPersona.fromMap(json.decode(source));

  @override
  List<Object?> get props => [
    id,
    name,
    gender,
    relationship,
    traits,
    backstory,
    avatarPath,
  ];
}
