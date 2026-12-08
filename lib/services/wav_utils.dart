import 'dart:convert';
import 'dart:typed_data';

/// Gemini TTS raw PCM (L16) অডিওকে স্ট্যান্ডার্ড WAV ফাইলে রূপান্তর করে।
class WavUtils {
  /// 44-byte WAV header দিয়ে PCM ডেটা মুড়িয়ে সম্পূর্ণ WAV ফাইল বানায়।
  static Uint8List pcmToWav(
    Uint8List pcm, {
    int sampleRate = 24000,
    int channels = 1,
    int bitsPerSample = 16,
  }) {
    final dataLen = pcm.length;
    final blockAlign = channels * bitsPerSample ~/ 8;
    final byteRate = sampleRate * blockAlign;

    final out = BytesBuilder();
    out.add(ascii.encode('RIFF'));
    final riffSize = ByteData(4);
    riffSize.setUint32(0, 36 + dataLen, Endian.little);
    out.add(riffSize.buffer.asUint8List());
    out.add(ascii.encode('WAVE'));
    out.add(ascii.encode('fmt '));

    final fmt = ByteData(16);
    fmt.setUint32(0, 16, Endian.little); // chunk size
    fmt.setUint16(4, 1, Endian.little); // PCM format
    fmt.setUint16(6, channels, Endian.little);
    fmt.setUint32(8, sampleRate, Endian.little);
    fmt.setUint32(12, byteRate, Endian.little);
    fmt.setUint16(16, blockAlign, Endian.little);
    fmt.setUint16(18, bitsPerSample, Endian.little);
    out.add(fmt.buffer.asUint8List());

    out.add(ascii.encode('data'));
    final dataSize = ByteData(4);
    dataSize.setUint32(0, dataLen, Endian.little);
    out.add(dataSize.buffer.asUint8List());
    out.add(pcm);
    return out.toBytes();
  }

  /// mimeType (যেমন `audio/L16;codec=pcm;rate=24000`) থেকে স্যাম্পল রেট বের করে।
  static int sampleRateFromMime(String mime, {int fallback = 24000}) {
    final m = RegExp(r'rate=(\d+)').firstMatch(mime);
    if (m != null) {
      return int.tryParse(m.group(1)!) ?? fallback;
    }
    return fallback;
  }
}
