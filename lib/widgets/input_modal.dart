import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/file_service.dart';
import '../services/ai_service.dart';
import '../services/notes_provider.dart';
import '../services/database_service.dart';
import '../models/note.dart';
import '../screens/summary_screen.dart';

class InputModal extends StatefulWidget {
  const InputModal({super.key});

  @override
  State<InputModal> createState() => _InputModalState();
}

class _InputModalState extends State<InputModal>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _textController = TextEditingController();
  final TextEditingController _tagsController = TextEditingController();
  final FileService _fileService = FileService();
  final AIService _aiService = AIService();
  final DatabaseService _db = DatabaseService();

  bool _isLoading = false;
  String? _fileName;
  Uint8List? _fileBytes;
  String? _extractedText;
  String _selectedStyle = 'medium';
  final List<String> _tags = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _textController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    setState(() => _isLoading = true);
    try {
      FilePickerResult? result = await _fileService.pickFile();

      if (result != null) {
        PlatformFile file = result.files.first;
        Uint8List? bytes = await _fileService.getFileBytes(file);
        String? text;

        if (file.extension?.toLowerCase() == 'txt' && bytes != null) {
          text = String.fromCharCodes(bytes);
        }

        setState(() {
          _fileName = file.name;
          _fileBytes = bytes;
          _extractedText = text;
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('File loaded: ${file.name}'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error reading file: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _processAndSummarize() async {
    final isFileTab = _tabController.index == 0;
    final textToProcess = isFileTab ? _extractedText : _textController.text;
    final bytesToProcess = isFileTab ? _fileBytes : null;

    if ((textToProcess == null || textToProcess.trim().isEmpty) &&
        bytesToProcess == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please provide some text or a file')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1. Summarize with selected style
      String summary = await _aiService.summarizeContent(
        text: textToProcess,
        fileBytes: bytesToProcess,
        mimeType: isFileTab && _fileName?.toLowerCase().endsWith('.pdf') == true
            ? 'application/pdf'
            : null,
        style: _selectedStyle,
      );

      // 2. Generate Title
      String title = isFileTab && _fileName != null
          ? _fileName!.replaceAll(RegExp(r'\.[^.]+$'), '')
          : _generateTitle(textToProcess ?? '');

      // 3. Create Note with style and tags
      final note = Note(
        title: title,
        content: summary,
        originalText: textToProcess ?? 'File: $_fileName',
        createdAt: DateTime.now(),
        summaryStyle: _selectedStyle,
        tags: _tags,
      );

      if (mounted) {
        // 4. Save to DB
        await Provider.of<NotesProvider>(context, listen: false).addNote(note);

        // 5. Update statistics
        final wordCount = (textToProcess ?? '').split(RegExp(r'\s+')).length;
        await _db.updateStatistics(1, wordCount);

        // 6. Navigate to Summary Screen
        if (!mounted) return;
        Navigator.pop(context); // Close modal
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => SummaryScreen(note: note)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _generateTitle(String content) {
    final lines = content.split('\n');
    final firstLine = lines.firstWhere(
      (line) => line.trim().isNotEmpty,
      orElse: () => 'Untitled Summary',
    );
    return firstLine.trim().length > 30
        ? '${firstLine.trim().substring(0, 30)}...'
        : firstLine.trim();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.7,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 16),
          // Handle bar
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // Tabs
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: const Color(0xFF2C3E50),
                  borderRadius: BorderRadius.circular(12),
                ),
                labelColor: Colors.white,
                unselectedLabelColor: Colors.grey[600],
                tabs: const [
                  Tab(text: 'Upload File'),
                  Tab(text: 'Paste Text'),
                ],
                dividerColor: Colors.transparent,
              ),
            ),
          ),

          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // File Upload Tab
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      InkWell(
                        onTap: _pickFile,
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          width: double.infinity,
                          height: 200,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: const Color(
                                0xFF2C3E50,
                              ).withValues(alpha: 0.2),
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            color: const Color(
                              0xFF2C3E50,
                            ).withValues(alpha: 0.05),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _fileName != null
                                    ? Icons.check_circle
                                    : Icons.cloud_upload,
                                size: 64,
                                color: const Color(0xFF2C3E50),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                _fileName ?? 'Tap to upload PDF or TXT',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2C3E50),
                                ),
                              ),
                              if (_fileName != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'File loaded successfully',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.green[700],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Paste Text Tab
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: TextField(
                    controller: _textController,
                    maxLines: null,
                    expands: true,
                    textAlignVertical: TextAlignVertical.top,
                    decoration: InputDecoration(
                      hintText: 'Paste your text here...',
                      filled: true,
                      fillColor: Colors.grey[50],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Style and Tags Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Summary Style',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2C3E50),
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _selectedStyle,
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'brief', child: Text('Brief')),
                    DropdownMenuItem(value: 'medium', child: Text('Medium')),
                    DropdownMenuItem(value: 'detailed', child: Text('Detailed')),
                    DropdownMenuItem(value: 'bullet_points', child: Text('Bullet Points')),
                    DropdownMenuItem(value: 'simple', child: Text('Simple Language')),
                    DropdownMenuItem(value: 'academic', child: Text('Academic')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedStyle = value);
                    }
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Tags (optional)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2C3E50),
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _tagsController,
                  decoration: InputDecoration(
                    hintText: 'Add tags separated by commas',
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _tags.clear();
                      _tags.addAll(
                        value.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty),
                      );
                    });
                  },
                ),
                if (_tags.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _tags.map((tag) {
                      return Chip(
                        label: Text(tag, style: const TextStyle(fontSize: 12)),
                        backgroundColor: Colors.blue[50],
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () {
                          setState(() {
                            _tags.remove(tag);
                            _tagsController.text = _tags.join(', ');
                          });
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Summarize Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12),
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _processAndSummarize,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2C3E50),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Summarize',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
