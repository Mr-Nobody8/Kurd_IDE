import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'package:web/web.dart' as web;

Future<String?> syncFileToDisk(String fileName, String content) async {
  return null;
}

Future<String?> saveFileAsToDisk(String fileName, String content) async {
  try {
    if (globalContext.has('showSaveFilePicker')) {
      final options = <String, dynamic>{
        'suggestedName': fileName,
        'types': [
          {
            'description': 'Java File',
            'accept': {
              'text/plain': ['.java'],
            },
          },
        ],
      }.jsify();

      final handlePromise = globalContext.callMethod<JSPromise<JSObject>>(
        'showSaveFilePicker'.toJS,
        options,
      );
      final handle = await handlePromise.toDart;
      final writablePromise = handle.callMethod<JSPromise<JSObject>>(
        'createWritable'.toJS,
      );
      final writable = await writablePromise.toDart;
      final writePromise = writable.callMethod<JSPromise<JSAny?>>(
        'write'.toJS,
        content.toJS,
      );
      await writePromise.toDart;
      final closePromise = writable.callMethod<JSPromise<JSAny?>>(
        'close'.toJS,
      );
      await closePromise.toDart;
      return fileName;
    }
  } catch (e) {
    if (e.toString().contains('AbortError')) return null;
  }

  try {
    final blob = web.Blob(
      <web.BlobPart>[content.toJS].toJS,
      web.BlobPropertyBag(type: 'text/plain;charset=utf-8'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = url
      ..download = fileName
      ..style.display = 'none';
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    Future.delayed(const Duration(seconds: 2), () {
      web.URL.revokeObjectURL(url);
    });
    return fileName;
  } catch (_) {
    return null;
  }
}
