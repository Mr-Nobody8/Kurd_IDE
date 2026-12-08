import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';

Future<String?> syncFileToDisk(String fileName, String content) async {
  return null;
}

Future<String?> saveFileAsToDisk(String fileName, String content) async {
  final bytes = Uint8List.fromList(utf8.encode(content));
  await FilePicker.platform.saveFile(
    dialogTitle: 'Save Java File',
    fileName: fileName,
    type: FileType.custom,
    allowedExtensions: ['java', 'txt'],
    bytes: bytes,
  );
  return fileName;
}
