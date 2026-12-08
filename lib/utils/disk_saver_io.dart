import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';

Future<String?> syncFileToDisk(String fileName, String content) async {
  try {
    final docDir = await getApplicationDocumentsDirectory();
    final sep = Platform.pathSeparator;
    final dir = Directory('${docDir.path}${sep}Kurd_IDE');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final file = File('${dir.path}$sep$fileName');
    await file.writeAsString(content);
    return file.path;
  } catch (_) {
    return null;
  }
}

Future<String?> saveFileAsToDisk(String fileName, String content) async {
  try {
    final bytes = Uint8List.fromList(utf8.encode(content));
    final outputPath = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Java File',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['java', 'txt'],
      bytes: bytes,
    );
    if (outputPath == null) return null;
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      final finalPath =
          outputPath.endsWith('.java') ? outputPath : '$outputPath.java';
      await File(finalPath).writeAsString(content);
      return finalPath;
    }
    return outputPath;
  } catch (_) {
    return null;
  }
}
