import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class PickedPhoto {
  const PickedPhoto(this.filename, this.bytes);
  final String filename;
  final List<int> bytes;
}

/// Wrapper so tests can replace the system photo picker.
abstract class PhotoPicker {
  Future<PickedPhoto?> pick();
}

class GalleryPhotoPicker implements PhotoPicker {
  @override
  Future<PickedPhoto?> pick() async {
    // Downscaled on the device: avatars are small, and this keeps phone
    // photos well under the server's 5 MB limit.
    final f = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    if (f == null) return null;
    return PickedPhoto(f.name, await f.readAsBytes());
  }
}

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => GalleryPhotoPicker(),
);
