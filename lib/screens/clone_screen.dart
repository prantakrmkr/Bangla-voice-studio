import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:share_plus/share_plus.dart';

import '../services/api_key_store.dart';
import '../services/elevenlabs_service.dart';
import '../services/history_store.dart';
import '../widgets/common.dart';

/// ElevenLabs দিয়ে ভয়েস ক্লোনিং এবং ক্লোনড ভয়েসে বাংলা ভয়েসওভার
class CloneScreen extends StatefulWidget {
  const CloneScreen({super.key});

  @override
  State<CloneScreen> createState() => _CloneScreenState();
}

class _CloneScreenState extends State<CloneScreen> {
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _textController = TextEditingController();

  bool _recording = false;
  Timer? _timer;
  int _recordSeconds = 0;
  String? _samplePath;
  bool _creating = false;

  List<ElevenVoice> _clonedVoices = [];
  String? _selectedVoiceId;
  String _modelId = 'eleven_v3';
  bool _loadingVoices = false;
  bool _generating = false;
  String? _lastPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadVoices());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    _player.dispose();
    _nameController.dispose();
    _textController.dispose();
    super.dispose();
  }

  // ---------- ক্লোনড ভয়েস লিস্ট ----------
  Future<void> _loadVoices() async {
    final store = ApiKeyStore();
    final key = await store.getElevenLabsKey();
    if ((key == null || key.isEmpty) && !await store.hasServer()) return;
    setState(() => _loadingVoices = true);
    try {
      final service = ElevenLabsService(key);
      final voices = await service.listClonedVoices();
      setState(() {
        _clonedVoices = voices;
        _selectedVoiceId = voices.isNotEmpty ? voices.first.id : null;
      });
    } on ElevenLabsException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } catch (_) {
      // নীরবে পাস — ইনিশিয়াল লোড
    } finally {
      if (mounted) setState(() => _loadingVoices = false);
    }
  }

  // ---------- রেকর্ডিং ----------
  Future<void> _startRecording() async {
    if (!await _recorder.hasPermission()) {
      if (mounted) {
        showSnack(context, 'মাইক্রোফোন পারমিশন দরকার। সেটিংসে গিয়ে পারমিশন দিন।',
            isError: true);
      }
      return;
    }
    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/clone_sample_${DateTime.now().millisecondsSinceEpoch}.wav';
    await _recorder.start(const RecordConfig(encoder: AudioEncoder.wav), path: path);
    setState(() {
      _recording = true;
      _recordSeconds = 0;
      _samplePath = path;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _recordSeconds++);
    });
  }

  Future<void> _stopRecording() async {
    _timer?.cancel();
    final path = await _recorder.stop();
    setState(() {
      _recording = false;
      _samplePath = path;
    });
    if (mounted && _recordSeconds < 30) {
      showSnack(context,
          'সতর্কতা: ভালো ক্লোনের জন্য অন্তত ৬০ সেকেন্ড পরিষ্কার রেকর্ডিং দিন।');
    }
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (result != null && result.files.single.path != null) {
      setState(() => _samplePath = result.files.single.path);
    }
  }

  void _playSample() async {
    if (_samplePath == null) return;
    await _player.play(DeviceFileSource(_samplePath!));
  }

  // ---------- ক্লোন তৈরি ----------
  Future<void> _createClone() async {
    final store = ApiKeyStore();
    final key = await store.getElevenLabsKey();
    if ((key == null || key.isEmpty) && !await store.hasServer()) {
      showSnack(context, 'প্রথমে Settings ট্যাবে ElevenLabs API key দিন অথবা সার্ভার মোড চালু করুন।',
          isError: true);
      return;
    }
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      showSnack(context, 'ভয়েসের নাম লিখুন।', isError: true);
      return;
    }
    if (_samplePath == null || !File(_samplePath!).existsSync()) {
      showSnack(context, 'আগে অডিও স্যাম্পল রেকর্ড বা সিলেক্ট করুন।',
          isError: true);
      return;
    }

    setState(() => _creating = true);
    try {
      final service = ElevenLabsService(key);
      await service.createClone(name: name, filePath: _samplePath!);
      _nameController.clear();
      setState(() => _samplePath = null);
      await _loadVoices();
      if (mounted) showSnack(context, 'ক্লোন তৈরি হয়ে গেছে! নিচের লিস্টে পাবেন।');
    } on ElevenLabsException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } catch (e) {
      if (mounted) showSnack(context, 'অপ্রত্যাশিত সমস্যা: $e', isError: true);
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  // ---------- ক্লোনড ভয়েসে TTS ----------
  Future<void> _generate() async {
    final store = ApiKeyStore();
    final key = await store.getElevenLabsKey();
    if ((key == null || key.isEmpty) && !await store.hasServer()) {
      showSnack(context, 'প্রথমে Settings ট্যাবে ElevenLabs API key দিন অথবা সার্ভার মোড চালু করুন।',
          isError: true);
      return;
    }
    if (_selectedVoiceId == null) {
      showSnack(context, 'আগে একটি ক্লোনড ভয়েস সিলেক্ট করুন।', isError: true);
      return;
    }
    final text = _textController.text.trim();
    if (text.isEmpty) {
      showSnack(context, 'বাংলা টেক্সট লিখুন।', isError: true);
      return;
    }

    await _player.stop();
    setState(() => _generating = true);
    try {
      final service = ElevenLabsService(key);
      final bytes = await service.synthesize(
        voiceId: _selectedVoiceId!,
        text: text,
        modelId: _modelId,
      );
      final path = await HistoryStore().saveAudio(bytes, 'mp3');
      await HistoryStore().add(HistoryEntry(
        title: text.length > 40 ? '${text.substring(0, 40)}…' : text,
        path: path,
        source: 'elevenlabs',
        createdAt: DateTime.now().toIso8601String(),
      ));
      setState(() => _lastPath = path);
      await _player.play(DeviceFileSource(path));
      if (mounted) showSnack(context, 'ভয়েসওভার তৈরি হয়েছে — হিস্টোরিতে সেভ করা আছে।');
    } on ElevenLabsException catch (e) {
      if (mounted) showSnack(context, e.message, isError: true);
    } catch (e) {
      if (mounted) showSnack(context, 'অপ্রত্যাশিত সমস্যা: $e', isError: true);
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  void _share() {
    if (_lastPath != null) {
      Share.shareXFiles([XFile(_lastPath!)], text: 'ক্লোনড ভয়েসে বাংলা ভয়েসওভার');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ভয়েস ক্লোন'),
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // নতুন ক্লোন তৈরি
            SectionCard(
              title: 'নতুন ভয়েস ক্লোন তৈরি',
              icon: Icons.mic,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'ভয়েসের নাম (যেমন: আমার কণ্ঠ)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'স্যাম্পল: অন্তত ৬০ সেকেন্ড পরিষ্কার, শব্দহীন রেকর্ডিং দিলে সবচেয়ে ভালো ক্লোন হয়।',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: _recording ? _stopRecording : _startRecording,
                        style: FilledButton.styleFrom(
                          backgroundColor:
                              _recording ? Colors.red : null,
                        ),
                        icon: Icon(_recording ? Icons.stop : Icons.fiber_manual_record),
                        label: Text(
                          _recording
                              ? 'থামান ($_recordSeconds সেকেন্ড)'
                              : 'রেকর্ড শুরু',
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _pickFile,
                        icon: const Icon(Icons.folder_open),
                        label: const Text('ফাইল'),
                      ),
                      if (_samplePath != null && !_recording) ...[
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          onPressed: _playSample,
                          icon: const Icon(Icons.play_arrow),
                          tooltip: 'স্যাম্পল শুনুন',
                        ),
                      ],
                    ],
                  ),
                  if (_samplePath != null && !_recording)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        'স্যাম্পল সিলেক্ট করা আছে ✓',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: Colors.green.shade700),
                      ),
                    ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _creating ? null : _createClone,
                    icon: _creating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.copy_all),
                    label: Text(_creating ? 'ক্লোন তৈরি হচ্ছে…' : 'ক্লোন তৈরি করুন'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ক্লোনড ভয়েসে TTS
            SectionCard(
              title: 'ক্লোনড ভয়েসে ভয়েসওভার',
              icon: Icons.record_voice_over,
              trailing: IconButton(
                onPressed: _loadingVoices ? null : _loadVoices,
                icon: const Icon(Icons.refresh),
                tooltip: 'রিফ্রেশ',
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_loadingVoices)
                    const Center(child: CircularProgressIndicator())
                  else if (_clonedVoices.isEmpty)
                    Text(
                      'এখনো কোনো ক্লোনড ভয়েস নেই। উপরের কার্ড থেকে তৈরি করুন।',
                      style: theme.textTheme.bodySmall,
                    )
                  else
                    DropdownButtonFormField<String>(
                      value: _selectedVoiceId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'আপনার ক্লোনড ভয়েস',
                      ),
                      items: _clonedVoices
                          .map((v) => DropdownMenuItem(
                                value: v.id,
                                child: Text(v.name),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _selectedVoiceId = v),
                    ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: _modelId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'মডেল',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'eleven_v3',
                        child: Text('Eleven v3 — বাংলায় সবচেয়ে প্রাকৃতিক (সুপারিশকৃত)'),
                      ),
                      DropdownMenuItem(
                        value: 'eleven_multilingual_v2',
                        child: Text('Multilingual v2 — বিকল্প'),
                      ),
                      DropdownMenuItem(
                        value: 'eleven_flash_v2_5',
                        child: Text('Flash v2.5 — দ্রুত ও কম খরচ'),
                      ),
                    ],
                    onChanged: (v) => setState(() => _modelId = v ?? _modelId),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _textController,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      hintText:
                          'ক্লোনড ভয়েসে যে বাংলা লেখা পড়াতে চান, এখানে লিখুন…',
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: _generating ? null : _generate,
                    icon: _generating
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(_generating ? 'তৈরি হচ্ছে…' : 'ভয়েসওভার তৈরি করুন'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_lastPath != null)
              SectionCard(
                title: 'তৈরি হওয়া অডিও',
                icon: Icons.play_circle_outline,
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      onPressed: () async {
                        if (_player.state == PlayerState.playing) {
                          await _player.pause();
                        } else {
                          await _player.play(DeviceFileSource(_lastPath!));
                        }
                        setState(() {});
                      },
                      icon: Icon(_player.state == PlayerState.playing
                          ? Icons.pause
                          : Icons.play_arrow),
                    ),
                    const Expanded(child: Text('MP3 • 44.1kHz • ElevenLabs')),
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
              'নোট: ElevenLabs ফ্রি প্ল্যানে ক্লোনিং করা যায় না — Starter প্ল্যান (মাসে ~৫ ডলার) থেকে শুরু করা যায়। ক্লোনড ভয়েসে টেক্সট-টু-স্পিচ ফ্রি কোটার অংশ দিয়েও চলে।',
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
