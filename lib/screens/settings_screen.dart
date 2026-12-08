import 'package:flutter/material.dart';

import '../services/api_key_store.dart';
import '../services/elevenlabs_service.dart';
import '../services/gemini_tts_service.dart';
import '../theme_controller.dart';
import '../widgets/common.dart';

/// API key সেট করার ও ব্যবহার গাইডের স্ক্রিন
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _geminiController = TextEditingController();
  final TextEditingController _elevenController = TextEditingController();
  final TextEditingController _serverUrlController = TextEditingController();
  final TextEditingController _serverTokenController = TextEditingController();
  bool _loading = true;
  bool _obscureGemini = true;
  bool _obscureEleven = true;
  bool _testingGemini = false;
  bool _testingEleven = false;

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  @override
  void dispose() {
    _geminiController.dispose();
    _elevenController.dispose();
    _serverUrlController.dispose();
    _serverTokenController.dispose();
    super.dispose();
  }

  Future<void> _loadKeys() async {
    final store = ApiKeyStore();
    final g = await store.getGeminiKey();
    final e = await store.getElevenLabsKey();
    final su = await store.getServerUrl();
    final st = await store.getServerToken();
    setState(() {
      _geminiController.text = g ?? '';
      _elevenController.text = e ?? '';
      _serverUrlController.text = su ?? '';
      _serverTokenController.text = st ?? '';
      _loading = false;
    });
  }

  Future<void> _saveServer() async {
    await ApiKeyStore().setServerUrl(_serverUrlController.text);
    await ApiKeyStore().setServerToken(_serverTokenController.text);
    final on = await ApiKeyStore().hasServer();
    if (mounted) {
      showSnack(context, on
          ? 'সার্ভার মোড চালু হয়েছে — এখন থেকে টোকেন দিয়ে চলবে।'
          : 'সেভ হয়েছে (URL ও টোকেন দুটোই দিন)।');
    }
  }

  Future<void> _testServer() async {
    final msg = await ApiKeyStore().serverQuota();
    if (mounted) showSnack(context, msg ?? 'আগে URL ও টোকেন দিন।', isError: msg == null);
  }

  Future<void> _clearServer() async {
    final store = ApiKeyStore();
    await store.setServerUrl('');
    await store.setServerToken('');
    if (mounted) {
      setState(() {
        _serverUrlController.clear();
        _serverTokenController.clear();
      });
      showSnack(context, 'সার্ভার মোড বন্ধ করা হয়েছে।');
    }
  }

  Future<void> _saveGemini() async {
    await ApiKeyStore().setGeminiKey(_geminiController.text);
    if (mounted) showSnack(context, 'Gemini API key সেভ হয়েছে।');
  }

  Future<void> _saveEleven() async {
    await ApiKeyStore().setElevenLabsKey(_elevenController.text);
    if (mounted) showSnack(context, 'ElevenLabs API key সেভ হয়েছে।');
  }

  Future<void> _testGemini() async {
    setState(() => _testingGemini = true);
    try {
      final ok = await GeminiTtsService(_geminiController.text.trim()).testKey();
      if (mounted) {
        showSnack(context,
            ok ? '✓ Gemini API key ঠিক আছে!' : '✗ Gemini API key কাজ করছে না।',
            isError: !ok);
      }
    } finally {
      if (mounted) setState(() => _testingGemini = false);
    }
  }

  Future<void> _testEleven() async {
    setState(() => _testingEleven = true);
    try {
      final ok =
          await ElevenLabsService(_elevenController.text.trim()).testKey();
      if (mounted) {
        showSnack(context,
            ok ? '✓ ElevenLabs API key ঠিক আছে!' : '✗ ElevenLabs API key কাজ করছে না।',
            isError: !ok);
      }
    } finally {
      if (mounted) setState(() => _testingEleven = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('সেটিংস'),
        backgroundColor: theme.colorScheme.surfaceContainerHighest,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // থিম
            SectionCard(
              title: 'থিম (রং)',
              icon: Icons.palette_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined),
                        label: Text('লাইট'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined),
                        label: Text('ডার্ক'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.settings_suggest_outlined),
                        label: Text('সিস্টেম'),
                      ),
                    ],
                    selected: {themeController.mode},
                    onSelectionChanged: (modes) =>
                        themeController.setMode(modes.first),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '"সিস্টেম" সিলেক্ট করলে ফোনের নিজস্ব লাইট/ডার্ক মোড অনুযায়ী অটোমেটিক বদলাবে। পছন্দ সেভ থাকে।',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // সার্ভার মোড
            SectionCard(
              title: 'সার্ভার মোড (API key ছাড়া ব্যবহার)',
              icon: Icons.public,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'অ্যাপ-অপারেটরের দেওয়া টোকেন থাকলে নিজের কোনো API key ছাড়াই সব ফিচার চলবে। দুটোই থাকলে সার্ভার মোড আগে ব্যবহার হবে।',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _serverUrlController,
                    decoration: const InputDecoration(
                      labelText: 'সার্ভার URL (যেমন https://bvs-proxy.onrender.com)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _serverTokenController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'সার্ভার টোকেন (bvs_…)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _saveServer,
                          icon: const Icon(Icons.save),
                          label: const Text('সেভ'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _testServer,
                          icon: const Icon(Icons.data_usage),
                          label: const Text('কোটা চেক'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _clearServer,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('মুছুন'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Gemini
            SectionCard(
              title: 'Gemini API key (ভয়েসওভারের জন্য)',
              icon: Icons.key,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _geminiController,
                    obscureText: _obscureGemini,
                    decoration: InputDecoration(
                      labelText: 'Google AI Studio API key',
                      suffixIcon: IconButton(
                        icon: Icon(_obscureGemini
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => _obscureGemini = !_obscureGemini),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _saveGemini,
                          icon: const Icon(Icons.save),
                          label: const Text('সেভ করুন'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              _testingGemini ? null : _testGemini,
                          icon: _testingGemini
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.check_circle_outline),
                          label: const Text('টেস্ট'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ElevenLabs
            SectionCard(
              title: 'ElevenLabs API key (ভয়েস ক্লোনের জন্য)',
              icon: Icons.vpn_key,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _elevenController,
                    obscureText: _obscureEleven,
                    decoration: InputDecoration(
                      labelText: 'ElevenLabs API key',
                      suffixIcon: IconButton(
                        icon: Icon(_obscureEleven
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => _obscureEleven = !_obscureEleven),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _saveEleven,
                          icon: const Icon(Icons.save),
                          label: const Text('সেভ করুন'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              _testingEleven ? null : _testEleven,
                          icon: _testingEleven
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.check_circle_outline),
                          label: const Text('টেস্ট'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // গাইড
            SectionCard(
              title: 'কীভাবে API key পাবেন (ফ্রি)',
              icon: Icons.help_outline,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _guideStep(
                    theme,
                    '১. Gemini (Google AI Studio)',
                    'aistudio.google.com ওয়েবসাইটে যান → Google অ্যাকাউন্টে লগইন → "Get API key" বাটনে ক্লিক → "Create API key" → কী কপি করে উপরে বসান। ফ্রি টিয়ারে দিনে হাজার হাজার রিকোয়েস্ট পাওয়া যায়।',
                  ),
                  const SizedBox(height: 12),
                  _guideStep(
                    theme,
                    '২. ElevenLabs',
                    'elevenlabs.io ওয়েবসাইটে সাইন আপ করুন → প্রোফাইল আইকন → "API Keys" → "Create API Key" → কী কপি করে বসান। ফ্রি অ্যাকাউন্টে মাসে প্রায় ১০ হাজার ক্যারেক্টার পাওয়া যায়। ভয়েস ক্লোনিং-এর জন্য Starter প্ল্যান (মাসে ~৫ ডলার) দরকার।',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'নিরাপত্তা: কী দুটি শুধু আপনার ফোনেই সেভ থাকে, কোনো সার্ভারে পাঠানো হয় না।',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            SectionCard(
              title: 'অ্যাপ সম্পর্কে',
              icon: Icons.info_outline,
              child: Text(
                'Bangla Voice Studio v1.0\n'
                '• ভয়েসওভার: Google Gemini TTS (৩০ ভয়েস, ১০ স্টাইল)\n'
                '• ক্লোনিং: ElevenLabs Instant Voice Clone (eleven_v3 মডেল)\n'
                '• বাংলা টেক্সট থেকে সরাসরি প্রাকৃতিক কণ্ঠ\n'
                '• অডিও শেয়ার ও হিস্টোরি ম্যানেজমেন্ট',
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _guideStep(ThemeData theme, String title, String body) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(body, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
