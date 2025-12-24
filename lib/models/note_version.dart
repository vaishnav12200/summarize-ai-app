class NoteVersion {
  final int? id;
  final int noteId;
  final String content;
  final String summaryStyle;
  final DateTime createdAt;

  NoteVersion({
    this.id,
    required this.noteId,
    required this.content,
    required this.summaryStyle,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'noteId': noteId,
      'content': content,
      'summaryStyle': summaryStyle,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory NoteVersion.fromMap(Map<String, dynamic> map) {
    return NoteVersion(
      id: map['id'] as int?,
      noteId: map['noteId'] as int,
      content: map['content'] as String,
      summaryStyle: map['summaryStyle'] as String,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}
