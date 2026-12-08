import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../services/history_store.dart';
import '../widgets/common.dart';

/// তৈরি হওয়া সব অডিও ফাইলের হিস্টোরি
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final AudioPlayer _player = AudioPlayer();
  List<HistoryEntry> _entries = [];
  bool _loading = true;
  String? _playingPath;

  @override
  void initState() {
    super.initState();
    _refresh();

    _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        if (state != PlayerState.playing) _playingPath = null;
      });
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    final entries = await HistoryStore().load();
    setState(() {
      _entries = entries;
      _loading = false;
    });
  }

  Future<void> _play(HistoryEntry entry) async {
    if (_playingPath == entry.path) {
      await _player.stop();
      setState(() => _playingPath = null);
      return;
    }
    await _player.stop();
    await _player.play(DeviceFileSource(entry.path));
    setState(() => _playingPath = entry.path);
  }

  Future<void> _delete(HistoryEntry entry) async {
    await _player.stop();
    await HistoryStore().remove(entry);
    await _refresh();
  }

  String _fmtDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      return '${dt.day}/${dt.month}/${dt.year}  ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('হিস্টোরি'),
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
        actions: [
          IconButton(
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
            tooltip: 'রিফ্রেশ',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.library_music,
                          size: 64, color: theme.colorScheme.outline),
                      const SizedBox(height: 12),
                      const Text(
                        'এখনো কোনো ভয়েসওভার তৈরি হয়নি।\nভয়েসওভার বা ক্লোন ট্যাব থেকে শুরু করুন।',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: _entries.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, i) {
                    final entry = _entries[i];
                    final isPlaying = _playingPath == entry.path;
                    final isGemini = entry.source == 'gemini';
                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: theme.colorScheme.outlineVariant),
                      ),
                      child: ListTile(
                        leading: IconButton(
                          onPressed: () => _play(entry),
                          icon: Icon(
                            isPlaying
                                ? Icons.pause_circle
                                : Icons.play_circle_filled,
                            size: 36,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        title: Text(
                          entry.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${isGemini ? 'Gemini (WAV)' : 'ElevenLabs (MP3)'} • ${_fmtDate(entry.createdAt)}',
                          style: theme.textTheme.bodySmall,
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () =>
                                  Share.shareXFiles([XFile(entry.path)]),
                              icon: const Icon(Icons.share),
                              tooltip: 'শেয়ার',
                            ),
                            IconButton(
                              onPressed: () => _delete(entry),
                              icon: Icon(Icons.delete_outline,
                                  color: Colors.red.shade400),
                              tooltip: 'মুছুন',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
