import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_key_store.dart';

class ElevenLabsException implements Exception {
  final String message; // বাংলা ব্যবহারবান্ধব বার্তা
  ElevenLabsException(this.message);
  @override
  String toString() => message;
}

class ElevenVoice {
  final String id;
  final String name;
  final String category;
  ElevenVoice(this.id, this.name, this.category);

  bool get isCloned => category == 'cloned' || category == 'generated';
}

/// ElevenLabs সার্ভিস — ভয়েস ক্লোনিং এবং ক্লোনড ভয়েসে বাংলা TTS।
/// মডেল: eleven_v3 বাংলা (Bengali) সাপোর্ট করে।
/// সার্ভার মোড চালু থাকলে key ছাড়াই ব্যাকএন্ড প্রক্সি দিয়ে চলে।
class ElevenLabsService {
  final String? apiKey;
  ElevenLabsService(this.apiKey);

  static const _base = 'https://api.elevenlabs.io/v1';

  Map<String, String> get _headers => {'xi-api-key': apiKey ?? ''};

  Future<({String url, String token})?> _server() async {
    final store = ApiKeyStore();
    if (!await store.hasServer()) return null;
    return (
      url: ((await store.getServerUrl()) ?? '').trim().replaceAll(RegExp(r'/+$'), ''),
      token: ((await store.getServerToken()) ?? '').trim(),
    );
  }

  /// সব ভয়েসের লিস্ট (প্রি-মেড + আপনার ক্লোন)।
  Future<List<ElevenVoice>> listVoices() async {
    final srv = await _server();
    http.Response res;
    try {
      if (srv != null) {
        res = await http
            .get(Uri.parse('${srv.url}/api/voices?token=${srv.token}'))
            .timeout(const Duration(seconds: 30));
      } else {
        res = await http.get(Uri.parse('$_base/voices'), headers: _headers);
      }
    } catch (_) {
      throw ElevenLabsException('ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না। আবার চেষ্টা করুন।');
    }
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final voices = (data['voices'] as List? ?? [])
          .map<ElevenVoice>((v) => ElevenVoice(
                v['voice_id'] ?? '',
                v['name'] ?? 'বেনামি',
                v['category'] ?? 'generated',
              ))
          .toList();
      if (srv != null) return voices.where((v) => v.isCloned || v.category == 'generated').toList();
      return voices;
    }
    throw ElevenLabsException(_friendlyError(res.statusCode, res.body));
  }

  /// শুধু আপনার ক্লোন করা ভয়েসগুলো।
  Future<List<ElevenVoice>> listClonedVoices() async {
    final all = await listVoices();
    return all.where((v) => v.isCloned).toList();
  }

  /// রেকর্ড/সিলেক্ট করা অডিও থেকে Instant Voice Clone তৈরি করে voice_id দেয়।
  Future<String> createClone({
    required String name,
    required String filePath,
  }) async {
    final srv = await _server();
    if (srv != null) {
      final audioB64 = base64Encode(await File(filePath).readAsBytes());
      http.Response res;
      try {
        res = await http
            .post(Uri.parse('${srv.url}/api/clone/add'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode(
                    {'name': name, 'audioBase64': audioB64, 'token': srv.token}))
            .timeout(const Duration(seconds: 120));
      } catch (_) {
        throw ElevenLabsException('সার্ভারে সংযোগ পাওয়া যাচ্ছে না। আবার চেষ্টা করুন।');
      }
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return data['voice_id'] as String;
      }
      throw ElevenLabsException(_friendlyError(res.statusCode, res.body));
    }

    if (apiKey == null || apiKey!.isEmpty) {
      throw ElevenLabsException('প্রথমে Settings-এ ElevenLabs API key দিন অথবা সার্ভার মোড চালু করুন।');
    }
    final req = http.MultipartRequest(
      'POST',
      Uri.parse('$_base/voices/add'),
    )..headers.addAll(_headers);

    req.fields['name'] = name;
    req.files
        .add(await http.MultipartFile.fromPath('files', filePath));

    http.StreamedResponse streamed;
    try {
      streamed = await req.send();
    } catch (_) {
      throw ElevenLabsException('ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না। আবার চেষ্টা করুন।');
    }
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final voiceId = data['voice_id'];
      if (voiceId == null || (voiceId as String).isEmpty) {
        throw ElevenLabsException('ক্লোন তৈরি হয়েছে কিন্তু voice_id পাওয়া যায়নি।');
      }
      return voiceId;
    }
    throw ElevenLabsException(_friendlyError(res.statusCode, res.body));
  }

  /// ক্লোনড ভয়েস দিয়ে বাংলা টেক্সট থেকে MP3 অডিও তৈরি করে।
  /// Bangla-র জন্য model_id = 'eleven_v3' সবচেয়ে ভালো।
  Future<Uint8List> synthesize({
    required String voiceId,
    required String text,
    String modelId = 'eleven_v3',
  }) async {
    final srv = await _server();
    if (srv != null) {
      http.Response res;
      try {
        res = await http
            .post(Uri.parse('${srv.url}/api/clone/tts'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'voiceId': voiceId,
                  'text': text,
                  'model': modelId,
                  'token': srv.token,
                }))
            .timeout(const Duration(seconds: 120));
      } catch (_) {
        throw ElevenLabsException('সার্ভারে সংযোগ পাওয়া যাচ্ছে না। আবার চেষ্টা করুন।');
      }
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return base64Decode(data['audio'] as String);
      }
      throw ElevenLabsException(_friendlyError(res.statusCode, res.body));
    }

    if (apiKey == null || apiKey!.isEmpty) {
      throw ElevenLabsException('প্রথমে Settings-এ ElevenLabs API key দিন অথবা সার্ভার মোড চালু করুন।');
    }
    final uri = Uri.parse(
        '$_base/text-to-speech/$voiceId?output_format=mp3_44100_128');
    http.Response res;
    try {
      res = await http.post(
        uri,
        headers: {
          ..._headers,
          'Content-Type': 'application/json',
          'Accept': 'audio/mpeg',
        },
        body: jsonEncode({
          'text': text,
          'model_id': modelId,
        }),
      );
    } catch (_) {
      throw ElevenLabsException('ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না। আবার চেষ্টা করুন।');
    }
    if (res.statusCode == 200) {
      return res.bodyBytes;
    }
    throw ElevenLabsException(_friendlyError(res.statusCode, res.body));
  }

  /// API key ঠিক আছে কি না পরীক্ষা করে।
  /// সার্ভার মোড চালু থাকলে প্রক্সির কোটা চেক করে।
  Future<bool> testKey() async {
    final store = ApiKeyStore();
    if (await store.hasServer()) {
      final q = await store.serverQuota();
      return q != null && q.contains('মাসে');
    }
    if (apiKey == null || apiKey!.isEmpty) return false;
    try {
      final res = await http.get(Uri.parse('$_base/user'), headers: _headers);
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  String _friendlyError(int code, String body) {
    String detail = '';
    String status = '';
    try {
      final data = jsonDecode(body);
      detail = data['detail']?['message'] ?? '';
      status = data['detail']?['status'] ?? '';
    } catch (_) {}

    if (code == 401) {
      return 'API key সঠিক নয়। Settings-এ গিয়ে ElevenLabs কী চেক করুন।';
    }
    if (code == 422 && status == 'detected_unusual_activity') {
      return 'ElevenLabs আপনার ব্যবহারে অস্বাভাবিক কিছু ধরেছে। ওয়েবসাইটে লগইন করে ভেরিফাই করুন।';
    }
    if (code == 401 || detail.toLowerCase().contains('cloning')) {
      return 'ভয়েস ক্লোনিং-এর জন্য ElevenLabs-এ Starter প্ল্যান বা তার বেশি লাগবে (ফ্রি প্ল্যানে ক্লোনিং নেই)।';
    }
    if (code == 422) {
      return 'ক্লোনিং ব্যর্থ হয়েছে। স্যাম্পল অডিওটি অন্তত ৬০ সেকেন্ড পরিষ্কার কণ্ঠের হতে হবে।${detail.isEmpty ? '' : '\n\nবিস্তারিত: $detail'}';
    }
    if (code == 429) {
      return 'মাসিক ক্যারেক্টার কোটা শেষ হয়ে গেছে। পরের মাসে রিসেট হবে অথবা প্ল্যান আপগ্রেড করুন।';
    }
    if (code == 404 && detail.toLowerCase().contains('voice')) {
      return 'ভয়েসটি খুঁজে পাওয়া যায়নি। লিস্ট রিফ্রেশ করে আবার চেষ্টা করুন।';
    }
    return 'সমস্যা হয়েছে (কোড $code)।${detail.isEmpty ? '' : '\n\nবিস্তারিত: $detail'}';
  }
}
