import 'dart:io';
import 'dart:typed_data';

Future<Uint8List?> readFileBytesIfSupported(dynamic file) async {
  if (file is File) {
    return file.readAsBytes();
  }
  return null;
}
