class Character {
  const Character({
    required this.id,
    required this.name,
    this.description = '',
    this.personality = '',
    this.avatarPath,
  });

  final String id;
  final String name;
  final String description;
  final String personality;
  final String? avatarPath;

  Character copyWith({
    String? name,
    String? description,
    String? personality,
    String? avatarPath,
  }) {
    return Character(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      personality: personality ?? this.personality,
      avatarPath: avatarPath ?? this.avatarPath,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'personality': personality,
        'avatarPath': avatarPath,
      };

  factory Character.fromJson(Map<String, Object?> json) {
    return Character(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      personality: json['personality'] as String? ?? '',
      avatarPath: json['avatarPath'] as String?,
    );
  }
}
