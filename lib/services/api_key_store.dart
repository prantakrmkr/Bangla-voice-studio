import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// API key গুলো শুধু ডিভাইসেই (SharedPreferences) সেভ থাকে,
/// কোনো সার্ভারে পাঠানো হয় না।
class ApiKeyStore {
  static const _geminiKey = 'gemini_api_key';
  static const _elevenLabsKey = 'elevenlabs_api_key';
  static const _serverUrl = 'server_url';
  static const _serverToken = 'server_token';

  Future<String?> getGeminiKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_geminiKey);
  }

  Future<void> setGeminiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_geminiKey, key.trim());
  }

  Future<String?> getElevenLabsKey() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_elevenLabsKey);
  }

  Future<void> setElevenLabsKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_elevenLabsKey, key.trim());
  }

  /* ------- সার্ভার মোড (টোকেন দিয়ে key ছাড়া ব্যবহার) ------- */

  Future<String?> getServerUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_serverUrl);
  }

  Future<void> setServerUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverUrl, url.trim());
  }

  Future<String?> getServerToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_serverToken);
  }

  Future<void> setServerToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverToken, token.trim());
  }

  /// সার্ভার মোড চালু কি না (URL ও টোকেন দুটোই থাকলে)।
  Future<bool> hasServer() async {
    final prefs = await SharedPreferences.getInstance();
    final url = prefs.getString(_serverUrl) ?? '';
    final token = prefs.getString(_serverToken) ?? '';
    return url.trim().isNotEmpty && token.trim().isNotEmpty;
  }

  Future<String?> serverQuota() async {
    final prefs = await SharedPreferences.getInstance();
    final url = (prefs.getString(_serverUrl) ?? '').trim();
    final token = (prefs.getString(_serverToken) ?? '').trim();
    if (url.isEmpty || token.isEmpty) return null;
    try {
      final res = await http
          .get(Uri.parse('$url/api/quota?token=$token'))
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return 'সার্ভারে সংযোগ হয়নি (কোড ${res.statusCode})।';
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      return 'এই মাসে: ${data['used']}/${data['limit']} ক্যারেক্টার';
    } catch (_) {
      return 'সার্ভারে পৌঁছানো যাচ্ছে না — URL চেক করুন।';
    }
  }
}
