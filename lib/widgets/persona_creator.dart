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

  Persona copyWith({
    String? name,
    String? description,
    String? avatarPath,
    List<String>? traits,
    String? voiceStyle,
  }) {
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
    id: json['id'] as String? ?? '',
    name: json['name'] as String? ?? '',
    description: json['description'] as String? ?? '',
    avatarPath: json['avatarPath'] as String? ?? '',
    traits: (json['traits'] as List<dynamic>?)?.cast<String>() ?? [],
    voiceStyle: json['voiceStyle'] as String? ?? 'neutral',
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
  static const int _maxNameLength = 40;
  static const int _maxDescriptionLength = 240;

  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  String _selectedAvatar = 'assets/img/zero_two/avatar.jpg';
  List<String> _traits = [];
  String _selectedVoice = 'neutral';

  final List<String> _availableAvatars = [
    'assets/img/zero_two/avatar.jpg',
    'assets/img/rem/avatar.jpg',
    'assets/img/celty/avatar.jpg',
    'assets/img/mikasa/avatar.jpg',
  ];

  final List<String> _availableVoices = [
    'neutral',
    'friendly',
    'professional',
    'playful',
  ];

  @override
  void initState() {
    super.initState();
    final persona = widget.initialPersona;
    _nameController = TextEditingController(text: persona?.name ?? '');
    _descriptionController = TextEditingController(
      text: persona?.description ?? '',
    );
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

  String? _validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Name cannot be empty';
    if (name.length > _maxNameLength) {
      return 'Name must be $_maxNameLength characters or fewer';
    }
    return null;
  }

  String? _validateDescription(String? value) {
    final description = value?.trim() ?? '';
    if (description.isEmpty) return 'Description cannot be empty';
    if (description.length > _maxDescriptionLength) {
      return 'Description must be $_maxDescriptionLength characters or fewer';
    }
    return null;
  }

  void _savePersona() {
    // #187: both name AND description are required — validate through the form
    // so errors are shown inline instead of silently saving an empty persona.
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final persona = Persona(
      id:
          widget.initialPersona?.id ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      description: _descriptionController.text.trim(),
      avatarPath: _selectedAvatar,
      traits: _traits,
      voiceStyle: _selectedVoice,
    );
    widget.onSave(persona);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        // #228: title follows the app's text theme instead of AppBar defaults.
        title: Text(
          widget.initialPersona == null ? 'Create Persona' : 'Edit Persona',
          style: theme.textTheme.titleLarge,
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Name'),
                maxLength: _maxNameLength,
                textInputAction: TextInputAction.next,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: _validateName,
              ),
              TextFormField(
                controller: _descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
                maxLength: _maxDescriptionLength,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: _validateDescription,
              ),
              const SizedBox(height: 16),
              DropdownButton<String>(
                value: _selectedVoice,
                items: _availableVoices
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
                onChanged: (v) =>
                    setState(() => _selectedVoice = v ?? 'neutral'),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _savePersona,
                child: const Text('Save Persona'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
