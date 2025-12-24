import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/notes_provider.dart';
import '../models/folder.dart';
import '../widgets/note_card.dart';
import 'summary_screen.dart';

class FolderDetailScreen extends StatelessWidget {
  final Folder folder;

  const FolderDetailScreen({super.key, required this.folder});

  @override
  Widget build(BuildContext context) {
    final notesProvider = Provider.of<NotesProvider>(context);
    final folderNotes = notesProvider.getNotesByFolder(folder.id);

    return Scaffold(
      appBar: AppBar(title: Text(folder.name)),
      body: folderNotes.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.note, size: 64, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No notes in this folder',
                    style: TextStyle(color: Colors.grey[600], fontSize: 16),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: folderNotes.length,
              itemBuilder: (context, index) {
                final note = folderNotes[index];
                return NoteCard(
                  note: note,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SummaryScreen(note: note),
                      ),
                    );
                  },
                  onBookmarkToggle: () {
                    notesProvider.toggleBookmark(note);
                  },
                );
              },
            ),
    );
  }
}
