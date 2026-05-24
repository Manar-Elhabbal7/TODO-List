import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';


/* I will use get storage for storing the theme using _box and _key
1. read the value of the mode from the box
2. save the value of the mode to the box
3. get the current theme mode
4. switch the theme and save the new value to the box
*/

class ThemeService {
  final _box = GetStorage(), _key = 'isDarkMode';

  bool _loadThemeFromBox() => _box.read(_key) ?? false;

  void _saveThemeToBox(bool isDarkMode) => _box.write(_key, isDarkMode);

  ThemeMode get theme => _loadThemeFromBox() ? ThemeMode.dark : ThemeMode.light;

  void switchTheme() {
    Get.changeThemeMode(_loadThemeFromBox() ? ThemeMode.light : ThemeMode.dark);
    _saveThemeToBox(!_loadThemeFromBox());
  }
}
