import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:file_picker/file_picker.dart';

class FileService {
  Future<FilePickerResult?> pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'txt',
        ], // docx support requires more complex parsing usually
      );
      return result;
    } catch (e) {
      debugPrint("Error picking file: $e");
      return null;
    }
  }

  Future<Uint8List?> getFileBytes(PlatformFile file) async {
    if (kIsWeb) {
      return file.bytes;
    } else {
      if (file.path != null) {
        return await File(file.path!).readAsBytes();
      }
    }
    return null;
  }
}
