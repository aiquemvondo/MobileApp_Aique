import 'dart:convert';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PhotoService {
  final ImagePicker _picker = ImagePicker();

  String _storageKey(String userId) => 'photos_$userId';

  Future<Uint8List?> pickPhoto(ImageSource source) async {
    final image = await _picker.pickImage(
      source: source,
      imageQuality: 60,
      maxWidth: 1000,
      maxHeight: 1000,
    );

    if (image == null) return null;

    return image.readAsBytes();
  }

  Future<List<String>> loadPhotos(String userId) async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getStringList(_storageKey(userId)) ?? [];
  }

  Future<void> savePhotos(String userId, List<String> photos) async {
    final prefs = await SharedPreferences.getInstance();

    final success = await prefs.setStringList(_storageKey(userId), photos);

    if (!success) {
      throw Exception('Unable to save photos.');
    }
  }

  String encodePhoto(Uint8List bytes) {
    return base64Encode(bytes);
  }

  Uint8List decodePhoto(String photo) {
    return base64Decode(photo);
  }
}
