import 'package:flutter/material.dart';

class Persona {
  final String id;
  final String name;
  final String description;
  final String avatarPath;
  final List<String> traits;
  final String voiceStyle;

  Persona({
    required this.id,
    required this.name,
    required this.description,
    required this.avatarPath,
    required this.traits,
    required this.voiceStyle,
  });

  Persona copyWith({String? name, String? description, String? avatarPath, List<String>? traits, String? voiceStyle}) {
    return Persona(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      avatarPath: avatarPath ?? this.avatarPath,
      traits: traits ?? this.traits,
      voiceStyle: voiceStyle ?? this.voiceStyle,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'avatarPath': avatarPath,
    'traits': traits,
    'voiceStyle': voiceStyle,
  };

  factory Persona.fromJson(Map<String, dynamic> json) => Persona(
    id: json['id'] as String,
    name: json['name'] as String,
    description: json['description'] as String,
    avatarPath: json['avatarPath'] as String,
    traits: List<String>.from(json['traits'] as List),
    voiceStyle: json['voiceStyle'] as String,
  );
}

class PersonaCreator extends StatefulWidget {
  final Persona? initialPersona;
  final Function(Persona) onSave;

  const PersonaCreator({super.key, this.initialPersona, required this.onSave});

  @override
  State<PersonaCreator> createState() => _PersonaCreatorState();
}

class _PersonaCreatorState extends State<PersonaCreator> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  String _selectedAvatar = 'assets/img/default_avatar.png';
  List<String> _traits = [];
  String _selectedVoice = 'neutral';

  final List<String> _availableAvatars = [
    'assets/img/default_avatar.png',
    'assets/img/avatar_1.png',
    'assets/img/avatar_2.png',
    'assets/img/avatar_3.png',
  ];

  final List<String> _availableVoices = ['neutral', 'friendly', 'professional', 'playful'];

  final List<String> _availableTraits = ['Shy', 'Confident', 'Intelligent', 'Playful', 'Serious', 'Empathetic'];

  @override
  void initState() {
    super.initState();
    final persona = widget.initialPersona;
    _nameController = TextEditingController(text: persona?.name ?? '');
    _descriptionController = TextEditingController(text: persona?.description ?? '');
    _selectedAvatar = persona?.avatarPath ?? _availableAvatars.first;
    _traits = persona?.traits ?? [];
    _selectedVoice = persona?.voiceStyle ?? 'neutral';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _toggleTrait(String trait) {
    setState(() {
      if (_traits.contains(trait)) {
        _traits.remove(trait);
      } else if (_traits.length < 5) {
        _traits.add(trait);
      }
    });
  }

  void _savePersona() {
    final persona = Persona(
      id: widget.initialPersona?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text,
      description: _descriptionController.text,
      avatarPath: _selectedAvatar,
      traits: _traits,
      voiceStyle: _selectedVoice,
    );
    widget.onSave(persona);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.initialPersona == null ? 'Create Persona' : 'Edit Persona')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _nameController, decoration: const InputDecoration(labelText: 'Name')),
            TextField(controller: _descriptionController, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
            const SizedBox(height: 16),
            DropdownButton<String>(value: _selectedVoice, items: _availableVoices.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(), onChanged: (v) => setState(() => _selectedVoice = v ?? 'neutral')),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: _savePersona, child: const Text('Save Persona')),
          ],
        ),
      ),
    );
  }
}