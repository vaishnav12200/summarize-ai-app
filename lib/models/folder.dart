class Folder {
  final int? id;
  final String name;
  final DateTime createdAt;

  Folder({this.id, required this.name, required this.createdAt});

  // Convert Folder to Map for database storage
  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'createdAt': createdAt.toIso8601String()};
  }

  // Create Folder from Map
  factory Folder.fromMap(Map<String, dynamic> map) {
    return Folder(
      id: map['id'] as int?,
      name: map['name'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  // Create a copy with modified fields
  Folder copyWith({int? id, String? name, DateTime? createdAt}) {
    return Folder(
      id: id ?? this.id,
      name: name ?? this.name,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
