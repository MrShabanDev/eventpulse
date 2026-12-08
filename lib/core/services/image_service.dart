import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// Poster picking/validation (FR-EVT-03).
/// Accepts JPG/PNG/WebP up to 5 MB — enforced before upload.
class ImageService {
  ImageService(this._picker);
  final ImagePicker _picker;

  static const int maxBytes = 5 * 1024 * 1024;
  static const List<String> allowedExtensions = ['jpg', 'jpeg', 'png', 'webp'];

  Future<PickedPoster?> pickPoster() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;

    final ext = file.path.split('.').last.toLowerCase();
    if (!allowedExtensions.contains(ext)) {
      throw const FormatException(
        'Poster must be a JPG, PNG or WebP image.',
      );
    }
    final bytes = await file.readAsBytes();
    if (bytes.length > maxBytes) {
      throw const FormatException(
        'Poster image must be 5 MB or smaller.',
      );
    }
    return PickedPoster(bytes: bytes, extension: ext, fileName: file.name);
  }
}

class PickedPoster {
  const PickedPoster({
    required this.bytes,
    required this.extension,
    required this.fileName,
  });

  final Uint8List bytes;
  final String extension;
  final String fileName;

  String get contentType => switch (extension) {
        'png' => 'image/png',
        'webp' => 'image/webp',
        _ => 'image/jpeg',
      };
}
