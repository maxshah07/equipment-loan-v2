import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class ConditionPhoto {
  Future<XFile?> captureConditionPhoto() {
    ImagePicker imagePicker = ImagePicker();

    return imagePicker.pickImage(
      source: ImageSource.camera,
      requestFullMetadata: false,
    );
  }

  Future<void> saveConditionPhoto(XFile photo, String filename) async {
    final directory = await getApplicationDocumentsDirectory();
    final String path = '${directory.path}/$filename';

    await photo.saveTo(path);
  }

  Future<File?> loadConditionPhoto(String filename) async {
    final directory = await getApplicationDocumentsDirectory();
    final String path = '${directory.path}/$filename';

    final File photo = File(path);

    final bool exists = await photo.exists();

    if (!exists) {
      return null;
    }

    return photo;
  }
}
