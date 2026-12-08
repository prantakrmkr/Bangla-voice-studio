/// Gemini TTS-এর ৩০টি প্রি-বিল্ট ভয়েস এবং বাংলা স্টাইল প্রিসেট
/// Gemini TTS বাংলা টেক্সট সাপোর্ট করে — স্টাইল নির্দেশনা English প্রম্পটে
/// দিলে মডেল সেটা ভালোভাবে ফলো করে, তাই প্রম্পটগুলো English-এ রাখা হয়েছে।

class GeminiVoice {
  final String name;
  final String bnDesc;
  const GeminiVoice(this.name, this.bnDesc);
}

const List<GeminiVoice> geminiVoices = [
  GeminiVoice('Zephyr', 'উজ্জ্বল ও প্রাণবন্ত (নারী)'),
  GeminiVoice('Charon', 'তথ্যপ্রদানকারী, দৃঢ় (পুরুষ)'),
  GeminiVoice('Kore', 'দৃঢ় ও আত্মবিশ্বাসী (নারী)'),
  GeminiVoice('Fenrir', 'উচ্চমাত্রার, আত্মবিশ্বাসী (পুরুষ)'),
  GeminiVoice('Leda', 'তারুণ্যপূর্ণ, প্রাণবন্ত (নারী)'),
  GeminiVoice('Orus', 'দৃঢ় ও ভারী কণ্ঠ (পুরুষ)'),
  GeminiVoice('Aoede', 'স্বচ্ছ ও মসৃণ (নারী)'),
  GeminiVoice('Callirrhoe', 'সহজ-সরল ও বন্ধুত্বপূর্ণ (নারী)'),
  GeminiVoice('Autonoe', 'উজ্জ্বল ও শুভ্র (নারী)'),
  GeminiVoice('Enceladus', 'ঘোষণামূলক, রুক্ষ (পুরুষ)'),
  GeminiVoice('Iapetus', 'পরিষ্কার, উচ্চারণ-বান্ধব (পুরুষ)'),
  GeminiVoice('Umbriel', 'শান্ত ও বিনয়ী (পুরুষ)'),
  GeminiVoice('Algieba', 'মসৃণ ও নরম (পুরুষ)'),
  GeminiVoice('Despina', 'মসৃণ ও স্বচ্ছ (নারী)'),
  GeminiVoice('Erinome', 'পরিষ্কার ও আবেগহীন (নারী)'),
  GeminiVoice('Algenib', 'খিটখিটে, রুক্ষ (পুরুষ)'),
  GeminiVoice('Rasalgethi', 'তথ্যপ্রদানকারী, স্পষ্ট (পুরুষ)'),
  GeminiVoice('Laomedeia', 'উচ্চমাত্রার, উৎসাহী (নারী)'),
  GeminiVoice('Achernar', 'নরম ও কোমল (নারী)'),
  GeminiVoice('Alnilam', 'দৃঢ় ও শক্তিশালী (নারী)'),
  GeminiVoice('Schedar', 'সমান, নিরপেক্ষ (পুরুষ)'),
  GeminiVoice('Gacrux', 'পরিণত বয়সের কণ্ঠ (নারী)'),
  GeminiVoice('Pulcherrima', 'তীক্ষ্ণ ও দ্রুত (নারী)'),
  GeminiVoice('Achird', 'বন্ধুত্বপূর্ণ, আলাপচারিতা (পুরুষ)'),
  GeminiVoice('Zubenelgenubi', 'আলগা ও আড়ালের কথোপকথন (পুরুষ)'),
  GeminiVoice('Vindemiatrix', 'মৃদু, ভদ্র (নারী)'),
  GeminiVoice('Sadachbia', 'প্রাণবন্ত, দ্রুত (পুরুষ)'),
  GeminiVoice('Sadaltager', 'জ্ঞানী, বিশ্লেষক (পুরুষ)'),
  GeminiVoice('Sulafat', 'উষ্ণ ও আন্তরিক (নারী)'),
];

class StylePreset {
  final String label;
  final String prompt;
  const StylePreset(this.label, this.prompt);
}

const List<StylePreset> stylePresets = [
  StylePreset('স্বাভাবিক', ''),
  StylePreset('সংবাদ উপস্থাপনা',
      'Read this like a professional Bangla news anchor, clear neutral broadcast tone: '),
  StylePreset('হাসিখুশি',
      'Say this in a cheerful, warm and friendly tone with a gentle smile in the voice: '),
  StylePreset('গল্প বলা',
      'Narrate this like a storyteller telling an engaging Bangla story, expressive and gentle: '),
  StylePreset('বিজ্ঞাপন',
      'Say this like an energetic advertising voice-over, exciting and persuasive: '),
  StylePreset('আবেগপূর্ণ',
      'Say this softly with deep emotion, warmth and sincerity: '),
  StylePreset('শিক্ষামূলক',
      'Explain this clearly like a friendly teacher speaking Bangla, slow and easy to follow: '),
  StylePreset('থ্রিলার',
      'Narrate this in a suspenseful, dramatic tone: '),
  StylePreset('দ্রুত উচ্চারণ',
      'Say this quickly and energetically at a fast pace: '),
  StylePreset('ধীর ও শান্ত',
      'Say this slowly and calmly, with a relaxed peaceful tone: '),
];
