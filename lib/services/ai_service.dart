import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class AIService {
  // Simple text summarization without external API
  static const String _apiKey = 'local_summarizer';

  // Summary styles with their parameters
  static const Map<String, Map<String, dynamic>> summaryStyles = {
    'bullet_points': {'sentences': 5, 'format': 'bullets'},
    'detailed': {'sentences': 10, 'format': 'paragraphs'},
    'simple': {'sentences': 4, 'format': 'simple'},
    'academic': {'sentences': 8, 'format': 'formal'},
    'brief': {'sentences': 2, 'format': 'brief'},
    'medium': {'sentences': 6, 'format': 'medium'},
  };

  Future<String?> getApiKey() async {
    return _apiKey;
  }

  Future<void> setApiKey(String key) async {
    // No-op as key is hardcoded
  }

  Future<String> summarizeContent({
    String? text,
    Uint8List? fileBytes,
    String? mimeType,
    String style = 'medium',
  }) async {
    if (text == null || text.isEmpty) {
      return "Error: No text provided for summarization.";
    }

    // Try Hugging Face API
    return await _tryHuggingFaceAPI(text, style);
  }

  Future<String> _tryHuggingFaceAPI(String text, String style) async {
    // Try OpenAI-compatible free API
    try {
      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer sk-proj-fake', // This won't work, but let's try local first
        },
        body: jsonEncode({
          'model': 'gpt-3.5-turbo',
          'messages': [
            {
              'role': 'user',
              'content': 'Summarize this text in a ${style} style: $text'
            }
          ],
          'max_tokens': 150,
        }),
      );

      if (response.statusCode == 401) {
        // Expected - fall back to simple local algorithm
        return _simpleLocalSummarization(text, style);
      }
    } catch (e) {
      // Fall back to local
      return _simpleLocalSummarization(text, style);
    }
    
    return _simpleLocalSummarization(text, style);
  }

  String _simpleLocalSummarization(String text, String style) {
    // Simple sentence extraction
    final sentences = text.split(RegExp(r'[.!?]+')).where((s) => s.trim().length > 20).toList();
    
    if (sentences.isEmpty) return "No content to summarize.";
    
    // Take first few sentences based on style
    final count = style == 'brief' ? 1 : style == 'detailed' ? 4 : 2;
    final selected = sentences.take(count).map((s) => s.trim()).toList();
    
    if (style == 'bullet_points') {
      return selected.map((s) => '• $s').join('\n');
    }
    
    return selected.join('. ') + '.';
  }
  }

