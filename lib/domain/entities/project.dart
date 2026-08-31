import 'package:equatable/equatable.dart';

/// A project is the top level of the Project → Task → Subtask hierarchy.
class Project extends Equatable {
  const Project({
    required this.id,
    required this.name,
    required this.description,
    required this.createdAt,
    this.archived = false,
  });

  final String id;
  final String name;
  final String description;
  final bool archived;
  final DateTime createdAt;

  Project copyWith({
    String? id,
    String? name,
    String? description,
    bool? archived,
    DateTime? createdAt,
  }) {
    return Project(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      archived: archived ?? this.archived,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'name': name,
      'description': description,
      'archived': archived,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Project.fromMap(Map<dynamic, dynamic> map) {
    return Project(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      archived: map['archived'] as bool? ?? false,
      createdAt: DateTime.tryParse(map['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }

  @override
  List<Object?> get props => <Object?>[id, name, description, archived, createdAt];
}
