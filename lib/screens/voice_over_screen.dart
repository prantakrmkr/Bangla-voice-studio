import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../config.dart';
import '../services/api_key_store.dart';
import '../services/gemini_tts_service.dart';
import '../services/history_store.dart';
import '../widgets/common.dart';

/// জেমিনি দিয়ে আনলিমিটেড বাংলা ভয়েসওভার তৈরির স্ক্রিন
class VoiceOverScreen extends StatefulWidget {
  const VoiceOverScreen({super.key});

  @override
  State<VoiceOverScreen> createState() => _VoiceOverScreenState();
}

class _VoiceOverScreenState extends State<VoiceOverScreen> {
  final TextEditingController _textController = TextEditingController();
  final AudioPlayer _player = AudioPlayer();

  String _voice = geminiVoices.first.name;
  int _styleIndex = 0;
  bool _generating = false;
  String? _lastPath;

  static const int _maxChars = 4500;

  @override
  void dispose() {
    _textController.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final store = ApiKeyStore();
    final key = await store.getGeminiKey();
    if ((key == null || key.isEmpty) && !await store.hasServer()) {
      showSnack(context, 'প্রথমে Settings ট্যাবে গিয়ে Gemini API key দিন অথবা সার্ভার মোড চালু করুন।',
          isError: true);
      return;
    }
    final text = _textController.text.trim();
    if (text.isEmpty) {
      showSnack(context, 'আগে বাংলা টেক্সট লিখুন।', isError: true);
      return;
    }

    await _player.stop();
    setState(() => _generating = true);
    try {
      final service = GeminiTtsService(key);
      final style = stylePresets[_styleIndex].prompt;
      final result = await service.synthesize(
        text: text,
        voice: _voice,
        stylePrompt: style,
      );
      final path = await HistoryStore().saveAudio(result.wavBytes, 'wav');
      await HistoryStore().add(HistoryEntry(
        title: text.length > 40 ? '${text.substring(0, 40)}…' : text,
        path: path,
        source: 'gemini',
        createdAt: DateTime.now().toIso8601String(),
      ));
      setState(() => _lastPath = path);
      await _player.play(DeviceFileSource(path));
      if (mounted) showSnack(context, 'ভয়েসওভার তৈরি হয়েছে — হিস্টোরিতে সেভ করা আছে।');
    } on GeminiTtsException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } catch (e) {
      if (mounted) showSnack(context, 'অপ্রত্যাশিত সমস্যা: $e', isError: true);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  void _togglePlay() async {
    if (_lastPath == null) return;
    if (_player.state == PlayerState.playing) {
      await _player.pause();
    } else {
      await _player.play(DeviceFileSource(_lastPath!));
    }
    setState(() {});
  }

  void _share() {
    if (_lastPath != null) {
      Share.shareXFiles([XFile(_lastPath!)], text: 'বাংলা ভয়েসওভার');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final playing = _player.state == PlayerState.playing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('বাংলা ভয়েসওভার'),
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // টেক্সট ইনপুট
            SectionCard(
              title: 'আপনার বাংলা লেখা',
              icon: Icons.edit_note,
              trailing: Text(
                '${_textController.text.length}/$_maxChars',
                style: theme.textTheme.bodySmall,
              ),
              child: TextField(
                controller: _textController,
                maxLines: 8,
                maxLength: _maxChars,
                decoration: const InputDecoration(
                  hintText:
                      'এখানে বাংলা লেখা লিখুন বা পেস্ট করুন… যেমন: আজকের দিনটি বেশ সুন্দর গেছে।',
                  counterText: '',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: 16),

            // ভয়েস নির্বাচন
            SectionCard(
              title: 'ভয়েস নির্বাচন',
              icon: Icons.graphic_eq,
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _voice,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: '৩০টি প্রাকৃতিক Gemini ভয়েস',
                    ),
                    items: geminiVoices
                        .map((v) => DropdownMenuItem(
                              value: v.name,
                              child: Text('${v.name} — ${v.bnDesc}'),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _voice = v ?? _voice),
                  ),
                  const SizedBox(height: 14),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text('স্টাইল / আবেগ',
                        style: theme.textTheme.bodyMedium),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: List.generate(stylePresets.length, (i) {
                      final selected = _styleIndex == i;
                      return ChoiceChip(
                        label: Text(stylePresets[i].label),
                        selected: selected,
                        onSelected: (_) => setState(() => _styleIndex = i),
                      );
                    }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // তৈরি করার বাটন
            FilledButton.icon(
              onPressed: _generating ? null : _generate,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              icon: _generating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome),
              label: Text(
                _generating ? 'তৈরি হচ্ছে… ১০-২০ সেকেন্ড লাগতে পারে' : 'ভয়েসওভার তৈরি করুন',
              ),
            ),
            const SizedBox(height: 16),

            // ফলাফল প্লেয়ার
            if (_lastPath != null)
              SectionCard(
                title: 'তৈরি হওয়া অডিও',
                icon: Icons.play_circle_outline,
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: _togglePlay,
                      icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('WAV • 24kHz • Gemini TTS')),
                    IconButton(
                      onPressed: _share,
                      icon: const Icon(Icons.share),
                      tooltip: 'শেয়ার করুন',
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 8),
            Text(
              'টিপস: Gemini ফ্রি টিয়ারেও TTS ব্যবহার করা যায়। আবেগ বা গতি বদলাতে টেক্সটের সাথে নির্দেশনা মিশিয়ে লিখুন, যেমন — "আনন্দিত গল্পের সুরে বলো:"',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
