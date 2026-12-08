import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// থিম মোড (লাইট / ডার্ক / সিস্টেম) পুরো অ্যাপের জন্য একটাই কন্ট্রোলার।
/// পছন্দ SharedPreferences-এ সেভ থাকে — অ্যাপ বন্ধ করলেও থাকে।
class ThemeController extends ChangeNotifier {
  static const _prefKey = 'theme_mode';

  ThemeMode _mode = ThemeMode.system;
  bool _loaded = false;

  ThemeMode get mode => _mode;
  bool get loaded => _loaded;

  /// অ্যাপ চালু হওয়ার সময় সেভ করা মোড লোড করে (await main() থেকে ডাকা হয়)।
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    switch (saved) {
      case 'light':
        _mode = ThemeMode.light;
        break;
      case 'dark':
        _mode = ThemeMode.dark;
        break;
      default:
        _mode = ThemeMode.system;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    final v = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      _ => 'system',
    };
    await prefs.setString(_prefKey, v);
  }
}

/// গ্লোবাল একক ইনস্ট্যান্স — সেটিংস স্ক্রিন থেকে বদলানো হয়।
final themeController = ThemeController();
