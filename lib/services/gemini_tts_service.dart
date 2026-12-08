import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'api_key_store.dart';
import 'wav_utils.dart';

class GeminiTtsException implements Exception {
  final String message; // বাংলা ব্যবহারবান্ধব বার্তা
  GeminiTtsException(this.message);
  @override
  String toString() => message;
}

class GeminiTtsResult {
  final Uint8List wavBytes;
  final int sampleRate;
  GeminiTtsResult(this.wavBytes, this.sampleRate);
}

/// Google Gemini TTS (gemini-2.5-flash-preview-tts) সার্ভিস।
/// বাংলা টেক্সটকে ৩০টি প্রাকৃতিক ভয়েসে ভয়েসওভারে রূপান্তর করে।
/// সার্ভার মোড চালু থাকলে key ছাড়াই ব্যাকএন্ড প্রক্সি দিয়ে চলে।
class GeminiTtsService {
  final String? apiKey;
  GeminiTtsService(this.apiKey);

  static const model = 'gemini-2.5-flash-preview-tts';
  static const _base =
      'https://generativelanguage.googleapis.com/v1beta/models';

  Uri get _ttsUri => Uri.parse('$_base/$model:generateContent?key=$apiKey');

  /// সার্ভার মোডে ব্যাকএন্ড প্রক্সি দিয়ে TTS।
  Future<GeminiTtsResult?> _synthesizeViaServer({
    required String prompt,
    required String voice,
  }) async {
    final store = ApiKeyStore();
    if (!await store.hasServer()) return null;
    final url = ((await store.getServerUrl()) ?? '').trim().replaceAll(RegExp(r'/+$'), '');
    final token = ((await store.getServerToken()) ?? '').trim();
    http.Response res;
    try {
      res = await http.post(
        Uri.parse('$url/api/tts'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'text': prompt, 'voice': voice, 'token': token}),
      ).timeout(const Duration(seconds: 120));
    } catch (_) {
      throw GeminiTtsException('সার্ভারে সংযোগ পাওয়া যাচ্ছে না। আবার চেষ্টা করুন।');
    }
    final data = jsonDecode(utf8.decode(res.bodyBytes));
    if (res.statusCode != 200) {
      throw GeminiTtsException((data['error'] as String?) ??
          _friendlyError(res.statusCode, res.body));
    }
    final String? audio = data['audio'];
    final rate = WavUtils.sampleRateFromMime((data['mimeType'] as String?) ?? '');
    if (audio == null || audio.isEmpty) {
      throw GeminiTtsException('অডিও ডেটা পাওয়া যায়নি। আবার চেষ্টা করুন।');
    }
    final pcm = base64Decode(audio);
    return GeminiTtsResult(WavUtils.pcmToWav(pcm, sampleRate: rate), rate);
  }

  /// টেক্সট থেকে WAV অডিও বাইট তৈরি করে।
  Future<GeminiTtsResult> synthesize({
    required String text,
    required String voice,
    String stylePrompt = '',
  }) async {
    final style = stylePrompt.isEmpty ? '' : '$stylePrompt\n';
    // স্ক্রিপ্টের ভেতরে [expression] ট্যাগ থাকলে সেগুলো পড়বে না,
    // বরং সেই জায়গায় সেই টোন/আবেগ perform করবে
    final hasTags = RegExp(r'\[[^\[\]]{1,60}\]').hasMatch(text);
    final String prompt;
    if (hasTags) {
      prompt = style +
          'You are performing a Bangla voice-over script. Read the script '
          'below aloud in Bangla, naturally and expressively, sentence by '
          'sentence. Words written inside [square brackets] are performance '
          'directions (emotion, tone or delivery cues) — do NOT read them '
          'aloud, do not translate them; instead perform that tone/emotion '
          'for the narration that follows.\nScript:\n$text';
    } else {
      prompt = style + text;
    }

    // সার্ভার মোড — প্রক্সি দিয়ে
    final viaServer = await _synthesizeViaServer(prompt: prompt, voice: voice);
    if (viaServer != null) return viaServer;

    if (apiKey == null || apiKey!.isEmpty) {
      throw GeminiTtsException('প্রথমে Settings-এ Gemini API key দিন অথবা সার্ভার মোড চালু করুন।');
    }

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': {
        'responseModalities': ['AUDIO'],
        'speechConfig': {
          'voiceConfig': {
            'prebuiltVoiceConfig': {'voiceName': voice}
          }
        }
      }
    });

    http.Response res;
    try {
      res = await http.post(
        _ttsUri,
        headers: {'Content-Type': 'application/json'},
        body: body,
      );
    } catch (_) {
      throw GeminiTtsException('ইন্টারনেট সংযোগ পাওয়া যাচ্ছে না। আবার চেষ্টা করুন।');
    }

    if (res.statusCode == 200) {
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      final candidates = data['candidates'];
      if (candidates == null || (candidates as List).isEmpty) {
        throw GeminiTtsException('অডিও তৈরি করা যায়নি (ফাঁপা রেসপন্স)। টেক্সট পরিবর্তন করে চেষ্টা করুন।');
      }
      final part = candidates[0]?['content']?['parts'];
      if (part == null || (part as List).isEmpty) {
        throw GeminiTtsException('অডিও তৈরি করা যায়নি। আবার চেষ্টা করুন।');
      }
      final inline = part[0]?['inlineData'];
      final String? b64 = inline?['data'];
      final String? mime = inline?['mimeType'];
      if (b64 == null || b64.isEmpty) {
        throw GeminiTtsException('অডিও ডেটা পাওয়া যায়নি। আবার চেষ্টা করুন।');
      }
      final pcm = base64Decode(b64);
      final rate = WavUtils.sampleRateFromMime(mime ?? '');
      return GeminiTtsResult(WavUtils.pcmToWav(pcm, sampleRate: rate), rate);
    }

    throw GeminiTtsException(_friendlyError(res.statusCode, res.body));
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
      final res = await http.get(Uri.parse('$_base?key=$apiKey'));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  String _friendlyError(int code, String body) {
    String detail = '';
    try {
      final data = jsonDecode(body);
      detail = data['error']?['message'] ?? '';
    } catch (_) {}

    switch (code) {
      case 400:
        if (detail.toLowerCase().contains('api key')) {
          return 'API key সঠিক নয়। Settings-এ গিয়ে কী চেক করুন।';
        }
        return 'অনুরোধটি গ্রহণযোগ্য নয়। টেক্সটের দৈর্ঘ্য কমিয়ে চেষ্টা করুন।${detail.isEmpty ? '' : '\n\nবিস্তারিত: $detail'}';
      case 403:
        return 'অনুমতি নেই — API key বাতিল হয়ে গেছে বা TTS এক্সেস চালু নেই।';
      case 429:
        return 'আজকের ফ্রি কোটা শেষ হয়ে গেছে। কিছুক্ষণ পরে চেষ্টা করুন অথবা billing চালু করুন।';
      case 500:
      case 503:
        return 'Google সার্ভারে সাময়িক সমস্যা। একটু পরে আবার চেষ্টা করুন।';
      default:
        return 'সমস্যা হয়েছে (কোড $code)।${detail.isEmpty ? '' : '\n\nবিস্তারিত: $detail'}';
    }
  }
}
