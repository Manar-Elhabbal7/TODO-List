import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class ProfileController extends GetxController {
  final _box = GetStorage();
  final _nameKey = 'userName';
  final _imageKey = 'userImage';

  var name = 'User'.obs;
  var imagePath = ''.obs;

  @override
  void onInit() {
    super.onInit();
    loadProfile();
  }

  void loadProfile() {
    name.value = _box.read(_nameKey) ?? 'User';
    imagePath.value = _box.read(_imageKey) ?? '';
  }

  void updateName(String newName) {
    name.value = newName.isNotEmpty ? newName : 'User';
    _box.write(_nameKey, name.value);
  }

  void updateImagePath(String newPath) {
    imagePath.value = newPath;
    _box.write(_imageKey, newPath);
  }
}
