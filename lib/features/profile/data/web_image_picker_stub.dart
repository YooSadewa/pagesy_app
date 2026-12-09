import 'dart:typed_data';

class PickedWebImage {
  final Uint8List bytes;
  final String name;

  const PickedWebImage({required this.bytes, required this.name});
}

Future<PickedWebImage?> pickImageFromBrowser() async => null;
