class Note {
  final int? id;
  final String title;
  final String content;
  final String originalText;
  final int? folderId;
  final DateTime createdAt;
  final bool isBookmarked;
  final String summaryStyle;
  final List<String> tags;

  Note({
    this.id,
    required this.title,
    required this.content,
    required this.originalText,
    this.folderId,
    required this.createdAt,
    this.isBookmarked = false,
    this.summaryStyle = 'medium',
    this.tags = const [],
  });

  // Convert Note to Map for database storage
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'originalText': originalText,
      'folderId': folderId,
      'createdAt': createdAt.toIso8601String(),
      'isBookmarked': isBookmarked ? 1 : 0,
      'summaryStyle': summaryStyle,
      'tags': tags.join(','),
    };
  }

  // Create Note from Map
  factory Note.fromMap(Map<String, dynamic> map) {
    final tagsString = map['tags'] as String? ?? '';
    return Note(
      id: map['id'] as int?,
      title: map['title'] as String,
      content: map['content'] as String,
      originalText: map['originalText'] as String,
      folderId: map['folderId'] as int?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      isBookmarked: (map['isBookmarked'] as int) == 1,
      summaryStyle: map['summaryStyle'] as String? ?? 'medium',
      tags: tagsString.isEmpty ? [] : tagsString.split(','),
    );
  }

  // Create a copy with modified fields
  Note copyWith({
    int? id,
    String? title,
    String? content,
    String? originalText,
    int? folderId,
    DateTime? createdAt,
    bool? isBookmarked,
    String? summaryStyle,
    List<String>? tags,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      originalText: originalText ?? this.originalText,
      folderId: folderId ?? this.folderId,
      createdAt: createdAt ?? this.createdAt,
      isBookmarked: isBookmarked ?? this.isBookmarked,
      summaryStyle: summaryStyle ?? this.summaryStyle,
      tags: tags ?? this.tags,
    );
  }
}
