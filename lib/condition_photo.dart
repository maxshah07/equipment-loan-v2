import 'package:image_picker/image_picker.dart';

class ConditionPhoto {
  Future<XFile?> captureConditionPhoto() {
    ImagePicker imagePicker = ImagePicker();

    return imagePicker.pickImage(
      source: ImageSource.camera,
      requestFullMetadata: false,
    );
  }
}
