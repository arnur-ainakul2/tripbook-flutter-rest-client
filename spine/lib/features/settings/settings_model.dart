// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings that survive a kill-and-reopen; read before `runApp`.
class SettingsModel extends ChangeNotifier {
  SettingsModel(this._prefs, {bool dark = false, String? avatarPath})
    : _dark = dark,
      _avatarPath = avatarPath;

  final SharedPreferencesAsync _prefs;

  bool _dark;
  String? _avatarPath;

  bool get dark => _dark;
  String? get avatarPath => _avatarPath;

  Future<void> setDark(bool value) async {
    _dark = value;
    notifyListeners();
    await _prefs.setBool('darkMode', value);
  }

  Future<void> setAvatarPath(String? value) async {
    _avatarPath = value;
    notifyListeners();
    if (value == null) {
      await _prefs.remove('avatarPath');
    } else {
      await _prefs.setString('avatarPath', value);
    }
  }
}
