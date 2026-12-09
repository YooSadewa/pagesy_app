import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

class PickedWebImage {
  final Uint8List bytes;
  final String name;

  const PickedWebImage({required this.bytes, required this.name});
}

Future<PickedWebImage?> pickImageFromBrowser() async {
  final input = web.document.createElement('input') as web.HTMLInputElement
    ..type = 'file'
    ..accept = 'image/*';

  final completer = Completer<PickedWebImage?>();

  input.onchange = ((web.Event _) {
    final files = input.files;
    if (files == null || files.length == 0) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }

    final file = files.item(0);
    if (file == null) {
      if (!completer.isCompleted) completer.complete(null);
      return;
    }

    final reader = web.FileReader();
    reader.onloadend = ((web.Event _) {
      final result = reader.result;
      if (result != null) {
        final buffer = (result as JSArrayBuffer).toDart;
        final bytes = buffer.asUint8List();
        if (!completer.isCompleted) {
          completer.complete(PickedWebImage(bytes: bytes, name: file.name));
        }
      } else {
        if (!completer.isCompleted) completer.complete(null);
      }
    }).toJS;

    reader.readAsArrayBuffer(file);
  }).toJS;

  input.click();
  return completer.future;
}
