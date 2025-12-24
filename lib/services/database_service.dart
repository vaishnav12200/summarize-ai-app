import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/note.dart';
import '../models/folder.dart';
import '../models/note_version.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  static Database? _database;

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'notes_summarizer.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create folders table
    await db.execute('''
      CREATE TABLE folders(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');

    // Create notes table
    await db.execute('''
      CREATE TABLE notes(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        originalText TEXT NOT NULL,
        folderId INTEGER,
        createdAt TEXT NOT NULL,
        isBookmarked INTEGER NOT NULL DEFAULT 0,
        summaryStyle TEXT NOT NULL DEFAULT 'medium',
        tags TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (folderId) REFERENCES folders (id) ON DELETE SET NULL
      )
    ''');

    // Create note_versions table
    await db.execute('''
      CREATE TABLE note_versions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        noteId INTEGER NOT NULL,
        content TEXT NOT NULL,
        summaryStyle TEXT NOT NULL,
        createdAt TEXT NOT NULL,
        FOREIGN KEY (noteId) REFERENCES notes (id) ON DELETE CASCADE
      )
    ''');

    // Create statistics table
    await db.execute('''
      CREATE TABLE statistics(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        totalSummaries INTEGER NOT NULL DEFAULT 0,
        totalWordsProcessed INTEGER NOT NULL DEFAULT 0,
        lastUpdated TEXT NOT NULL
      )
    ''');

    // Initialize statistics
    await db.insert('statistics', {
      'totalSummaries': 0,
      'totalWordsProcessed': 0,
      'lastUpdated': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add new columns to notes table
      await db.execute('ALTER TABLE notes ADD COLUMN summaryStyle TEXT NOT NULL DEFAULT "medium"');
      await db.execute('ALTER TABLE notes ADD COLUMN tags TEXT NOT NULL DEFAULT ""');

      // Create note_versions table
      await db.execute('''
        CREATE TABLE note_versions(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          noteId INTEGER NOT NULL,
          content TEXT NOT NULL,
          summaryStyle TEXT NOT NULL,
          createdAt TEXT NOT NULL,
          FOREIGN KEY (noteId) REFERENCES notes (id) ON DELETE CASCADE
        )
      ''');

      // Create statistics table
      await db.execute('''
        CREATE TABLE statistics(
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          totalSummaries INTEGER NOT NULL DEFAULT 0,
          totalWordsProcessed INTEGER NOT NULL DEFAULT 0,
          lastUpdated TEXT NOT NULL
        )
      ''');

      // Initialize statistics
      await db.insert('statistics', {
        'totalSummaries': 0,
        'totalWordsProcessed': 0,
        'lastUpdated': DateTime.now().toIso8601String(),
      });
    }
  }

  // ==================== FOLDER OPERATIONS ====================

  Future<int> createFolder(Folder folder) async {
    final db = await database;
    return await db.insert('folders', folder.toMap());
  }

  Future<List<Folder>> getAllFolders() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'folders',
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Folder.fromMap(maps[i]));
  }

  Future<Folder?> getFolderById(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'folders',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Folder.fromMap(maps.first);
  }

  Future<int> deleteFolder(int id) async {
    final db = await database;
    // This will set folderId to NULL for all notes in this folder
    return await db.delete('folders', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== NOTE OPERATIONS ====================

  Future<int> createNote(Note note) async {
    final db = await database;
    return await db.insert('notes', note.toMap());
  }

  Future<List<Note>> getAllNotes() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'notes',
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Note.fromMap(maps[i]));
  }

  Future<List<Note>> getNotesByFolder(int? folderId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps;

    if (folderId == null) {
      // Get notes without a folder
      maps = await db.query(
        'notes',
        where: 'folderId IS NULL',
        orderBy: 'createdAt DESC',
      );
    } else {
      maps = await db.query(
        'notes',
        where: 'folderId = ?',
        whereArgs: [folderId],
        orderBy: 'createdAt DESC',
      );
    }

    return List.generate(maps.length, (i) => Note.fromMap(maps[i]));
  }

  Future<Note?> getNoteById(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'notes',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Note.fromMap(maps.first);
  }

  Future<int> updateNote(Note note) async {
    final db = await database;
    return await db.update(
      'notes',
      note.toMap(),
      where: 'id = ?',
      whereArgs: [note.id],
    );
  }

  Future<int> deleteNote(int id) async {
    final db = await database;
    return await db.delete('notes', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> toggleBookmark(int id, bool isBookmarked) async {
    final db = await database;
    return await db.update(
      'notes',
      {'isBookmarked': isBookmarked ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> moveNoteToFolder(int noteId, int? folderId) async {
    final db = await database;
    return await db.update(
      'notes',
      {'folderId': folderId},
      where: 'id = ?',
      whereArgs: [noteId],
    );
  }

  // ==================== SEARCH OPERATIONS ====================

  Future<List<Note>> searchNotes(String query) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'notes',
      where: 'title LIKE ? OR content LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => Note.fromMap(maps[i]));
  }

  // ==================== UTILITY OPERATIONS ====================

  Future<int> getNotesCountInFolder(int folderId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM notes WHERE folderId = ?',
      [folderId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // ==================== VERSION OPERATIONS ====================

  Future<int> createNoteVersion(NoteVersion version) async {
    final db = await database;
    return await db.insert('note_versions', version.toMap());
  }

  Future<List<NoteVersion>> getVersionsByNoteId(int noteId) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'note_versions',
      where: 'noteId = ?',
      whereArgs: [noteId],
      orderBy: 'createdAt DESC',
    );
    return List.generate(maps.length, (i) => NoteVersion.fromMap(maps[i]));
  }

  Future<int> deleteVersion(int id) async {
    final db = await database;
    return await db.delete('note_versions', where: 'id = ?', whereArgs: [id]);
  }

  // ==================== STATISTICS OPERATIONS ====================

  Future<Map<String, dynamic>> getStatistics() async {
    final db = await database;
    final result = await db.query('statistics', limit: 1);
    if (result.isEmpty) {
      return {
        'totalSummaries': 0,
        'totalWordsProcessed': 0,
        'lastUpdated': DateTime.now().toIso8601String(),
      };
    }
    return result.first;
  }

  Future<void> updateStatistics(int summariesAdded, int wordsAdded) async {
    final db = await database;
    final stats = await getStatistics();
    final newTotal = (stats['totalSummaries'] as int) + summariesAdded;
    final newWords = (stats['totalWordsProcessed'] as int) + wordsAdded;
    
    await db.update(
      'statistics',
      {
        'totalSummaries': newTotal,
        'totalWordsProcessed': newWords,
        'lastUpdated': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [stats['id']],
    );
  }

  Future<int> getTotalNotesCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM notes');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> getBookmarkedNotesCount() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM notes WHERE isBookmarked = 1',
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<List<String>> getAllTags() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('notes');
    final Set<String> tags = {};
    
    for (var map in maps) {
      final tagsString = map['tags'] as String? ?? '';
      if (tagsString.isNotEmpty) {
        tags.addAll(tagsString.split(','));
      }
    }
    
    return tags.toList()..sort();
  }

  Future<List<Note>> getNotesByTag(String tag) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query('notes');
    final List<Note> notes = [];
    
    for (var map in maps) {
      final tagsString = map['tags'] as String? ?? '';
      if (tagsString.contains(tag)) {
        notes.add(Note.fromMap(map));
      }
    }
    
    return notes;
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
  }
}
