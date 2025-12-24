import 'package:flutter/foundation.dart';
import '../models/note.dart';
import '../models/folder.dart';
import 'database_service.dart';

class NotesProvider extends ChangeNotifier {
  final DatabaseService _dbService = DatabaseService();

  List<Note> _notes = [];
  List<Folder> _folders = [];
  bool _isLoading = false;

  List<Note> get notes => _notes;
  List<Folder> get folders => _folders;
  bool get isLoading => _isLoading;

  // Load all data from database
  Future<void> loadData() async {
    _isLoading = true;
    notifyListeners();

    try {
      _notes = await _dbService.getAllNotes();
      _folders = await _dbService.getAllFolders();
    } catch (e) {
      debugPrint('Error loading data: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  // ==================== NOTE OPERATIONS ====================

  Future<void> addNote(Note note) async {
    try {
      final id = await _dbService.createNote(note);
      final newNote = note.copyWith(id: id);
      _notes.insert(0, newNote);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding note: $e');
    }
  }

  Future<void> updateNote(Note note) async {
    try {
      await _dbService.updateNote(note);
      final index = _notes.indexWhere((n) => n.id == note.id);
      if (index != -1) {
        _notes[index] = note;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error updating note: $e');
    }
  }

  Future<void> deleteNote(int id) async {
    try {
      await _dbService.deleteNote(id);
      _notes.removeWhere((note) => note.id == id);
      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting note: $e');
    }
  }

  Future<void> toggleBookmark(Note note) async {
    try {
      final updatedNote = note.copyWith(isBookmarked: !note.isBookmarked);
      await _dbService.updateNote(updatedNote);
      final index = _notes.indexWhere((n) => n.id == note.id);
      if (index != -1) {
        _notes[index] = updatedNote;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error toggling bookmark: $e');
    }
  }

  Future<void> moveNoteToFolder(int noteId, int? folderId) async {
    try {
      await _dbService.moveNoteToFolder(noteId, folderId);
      final index = _notes.indexWhere((n) => n.id == noteId);
      if (index != -1) {
        _notes[index] = _notes[index].copyWith(folderId: folderId);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error moving note to folder: $e');
    }
  }

  List<Note> getNotesByFolder(int? folderId) {
    if (folderId == null) {
      return _notes.where((note) => note.folderId == null).toList();
    }
    return _notes.where((note) => note.folderId == folderId).toList();
  }

  // ==================== FOLDER OPERATIONS ====================

  Future<void> addFolder(Folder folder) async {
    try {
      final id = await _dbService.createFolder(folder);
      final newFolder = folder.copyWith(id: id);
      _folders.insert(0, newFolder);
      notifyListeners();
    } catch (e) {
      debugPrint('Error adding folder: $e');
    }
  }

  Future<void> deleteFolder(int id) async {
    try {
      await _dbService.deleteFolder(id);
      _folders.removeWhere((folder) => folder.id == id);

      // Update notes that were in this folder
      for (int i = 0; i < _notes.length; i++) {
        if (_notes[i].folderId == id) {
          _notes[i] = _notes[i].copyWith(folderId: null);
        }
      }

      notifyListeners();
    } catch (e) {
      debugPrint('Error deleting folder: $e');
    }
  }

  int getNotesCountInFolder(int folderId) {
    return _notes.where((note) => note.folderId == folderId).length;
  }

  // ==================== SEARCH OPERATIONS ====================

  Future<List<Note>> searchNotes(String query) async {
    if (query.isEmpty) return _notes;

    try {
      return await _dbService.searchNotes(query);
    } catch (e) {
      debugPrint('Error searching notes: $e');
      return [];
    }
  }
}
