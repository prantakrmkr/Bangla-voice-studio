import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HistoryEntry {
  final String title;
  final String path;
  final String source; // 'gemini' বা 'elevenlabs'
  final String createdAt;

  HistoryEntry({
    required this.title,
    required this.path,
    required this.source,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'path': path,
        'source': source,
        'createdAt': createdAt,
      };

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
        title: json['title'] ?? '',
        path: json['path'] ?? '',
        source: json['source'] ?? '',
        createdAt: json['createdAt'] ?? '',
      );
}

/// তৈরি হওয়া অডিও ফাইল ডিভাইসে সেভ করে এবং হিস্টোরি লিস্ট রাখে।
class HistoryStore {
  static const _historyKey = 'voice_history';

  /// অডিও বাইট ডিভাইসে সেভ করে ফাইলের path রিটার্ন করে।
  Future<String> saveAudio(Uint8List bytes, String ext) async {
    final dir = await getApplicationDocumentsDirectory();
    final name =
        'vo_${DateTime.now().millisecondsSinceEpoch}.${ext.startsWith('.') ? ext.substring(1) : ext}';
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  Future<List<HistoryEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_historyKey) ?? [];
    final list = <HistoryEntry>[];
    for (final item in raw) {
      try {
        // হালকা JSON decode (dart:convert ব্যবহার করা হয়েছে jsonDecode-এর বদলে সরাসরি)
        final map = _decode(item);
        final entry = HistoryEntry.fromJson(map);
        if (File(entry.path).existsSync()) {
          list.add(entry);
        }
      } catch (_) {
        // ভাঙা এন্ট্রি থাকলে স্কিপ
      }
    }
    return list;
  }

  Future<void> add(HistoryEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_historyKey) ?? [];
    raw.insert(0, _encode(entry.toJson()));
    await prefs.setStringList(_historyKey, raw);
  }

  Future<void> remove(HistoryEntry entry) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_historyKey) ?? [];
    final updated = <String>[];
    for (final item in raw) {
      final map = _decode(item);
      if (map['path'] != entry.path) {
        updated.add(item);
      }
    }
    await prefs.setStringList(_historyKey, updated);
    final f = File(entry.path);
    if (f.existsSync()) {
      await f.delete();
    }
  }

  // SharedPreferences এ StringList হিসেবে রাখার জন্য সিম্পল encode/decode
  static String _encode(Map<String, dynamic> map) {
    final parts = <String>[];
    map.forEach((k, v) {
      final safe = v.toString().replaceAll('||', '');
      parts.add('$k||$safe');
    });
    return parts.join(';;');
  }

  static Map<String, dynamic> _decode(String s) {
    final map = <String, dynamic>{};
    for (final part in s.split(';;')) {
      final idx = part.indexOf('||');
      if (idx > 0) {
        map[part.substring(0, idx)] = part.substring(idx + 2);
      }
    }
    return map;
  }
}
