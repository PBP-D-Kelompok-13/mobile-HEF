import 'dart:typed_data';

class RecipePhotoUpload {
  const RecipePhotoUpload._(this.bytes, this.fileName, this.subtype);

  static const maxBytes = 10 * 1024 * 1024;

  factory RecipePhotoUpload.fromBytes(Uint8List bytes) {
    if (bytes.isEmpty || bytes.length > maxBytes) {
      throw const FormatException('Choose a JPG or PNG up to 10 MB.');
    }
    if (_startsWith(bytes, const [0xff, 0xd8, 0xff])) {
      return RecipePhotoUpload._(bytes, 'recipe.jpg', 'jpeg');
    }
    if (_startsWith(bytes, const [
      0x89,
      0x50,
      0x4e,
      0x47,
      0x0d,
      0x0a,
      0x1a,
      0x0a,
    ])) {
      return RecipePhotoUpload._(bytes, 'recipe.png', 'png');
    }
    throw const FormatException('Choose a valid JPG or PNG.');
  }

  final Uint8List bytes;
  final String fileName;
  final String subtype;

  static bool _startsWith(Uint8List bytes, List<int> signature) {
    if (bytes.length < signature.length) return false;
    for (final (index, byte) in signature.indexed) {
      if (bytes[index] != byte) return false;
    }
    return true;
  }
}
