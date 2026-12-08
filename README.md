# Bangla Voice Studio — Bengali Text-to-Speech & Voice Cloning App

[![Build APK](https://github.com/prantakrmkr/Bangla-voice-studio/actions/workflows/build-apk.yml/badge.svg)](https://github.com/prantakrmkr/Bangla-voice-studio/actions/workflows/build-apk.yml)
[![Release](https://img.shields.io/github/v/release/prantakrmkr/Bangla-voice-studio)](https://github.com/prantakrmkr/Bangla-voice-studio/releases/latest)
[![Platform](https://img.shields.io/badge/platform-Android-green)](#-download-apk)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-blue)](https://flutter.dev)

**Bangla Voice Studio** is a free, open-source **Bengali text-to-speech (Bangla TTS)** app for Android built with Flutter. It converts Bangla text into natural-sounding speech using **Google Gemini TTS** (30 pre-built voices + 10 style presets) and creates **voice clones with ElevenLabs** — clone your own voice, then make unlimited Bengali voiceovers with it.

> **Download:** Go to [Releases](https://github.com/prantakrmkr/Bangla-voice-studio/releases/latest) and grab `bangla-voice-studio.apk`.

---

## ✨ Features

| Feature | Engine | Details |
|---|---|---|
| 🔊 Bengali text-to-speech | **Google Gemini TTS** (`gemini-2.5-flash-preview-tts`) | 30 natural voices, 10 style/emotion presets (news, ad, storytelling…), WAV output (24 kHz) |
| 🎙 Voice cloning | **ElevenLabs Instant Voice Clone** | Record 60s audio or upload a file → instant clone |
| 🗣 TTS with cloned voice | ElevenLabs `eleven_v3` | Reads Bengali text with your cloned voice, MP3 output |
| 💾 History & share | — | Every audio saved on device; play / share / delete |
| 🌓 Dark mode, Bangla UI | — | Full Bengali interface, light/dark/system theme |
| 🛡 Server mode (optional) | Node.js proxy | Users need **no API key** — a token-based proxy with monthly character quota |

> **"Unlimited" reality:** the app itself has no limits, but Google & ElevenLabs free-tier quotas apply. Gemini's free tier gives a generous daily TTS quota; ElevenLabs free gives ~10,000 characters/month. Paid plans remove those limits.

## 📲 Download APK

1. Open the [**Releases**](https://github.com/prantakrmkr/Bangla-voice-studio/releases/latest) page
2. Download **bangla-voice-studio.apk** from Assets
3. Install on any Android 6.0+ phone (allow "Install unknown apps" when prompted)

Every push to `main` automatically rebuilds the APK via GitHub Actions — the latest build always lands in Releases.

## 🚀 Quick Start (build from source)

### 1. Get free API keys

- **Gemini (for voiceover):** [aistudio.google.com](https://aistudio.google.com) → *Get API key* → *Create API key* (free tier works)
- **ElevenLabs (for cloning):** [elevenlabs.io](https://elevenlabs.io) → Profile → *API Keys* → *Create API Key* (cloning needs the Starter plan, ~$5/mo)

Keys are stored **only on your device** (SharedPreferences) — never sent anywhere.

### 2. Build

```bash
git clone https://github.com/prantakrmkr/Bangla-voice-studio.git
cd Bangla-voice-studio
bash build_apk.sh          # needs Flutter SDK; generates android/ and builds release APK
```

`scripts/prepare_android.py` auto-generates the `android/` platform (via `flutter create`), patches permissions (`INTERNET`, `RECORD_AUDIO`), sets the Bengali app label and `minSdk 23`. Or just let GitHub Actions build it for you.

### 3. Use the app

1. Install the APK → open **সেটিংস (Settings)** tab
2. Paste your Gemini / ElevenLabs keys → **টেস্ট** to verify
3. Write Bangla text in the **ভয়েসওভার** tab → pick voice + style → **ভয়েসওভার তৈরি করুন**

## 🛡 Server Mode (deploy for your users, no API keys needed)

`server/server.js` is a zero-dependency Node.js proxy. Your API keys stay on the server; users log in with a token that carries a monthly character quota. See [`server/README.md`](server/README.md) for endpoints, quota system and 5-minute deployment (Render / Railway / VPS).

```bash
GEMINI_API_KEY=... ELEVEN_API_KEY=... ADMIN_KEY=... node server.js
```

## 📁 Project Structure

```
lib/
├── main.dart                  # App entry, Material 3 themes
├── config.dart                # 30 Gemini voices + 10 Bangla style presets
├── theme_controller.dart      # Light/dark/system theme state
├── screens/
│   ├── home_shell.dart        # Bottom navigation shell
│   ├── voice_over_screen.dart # Gemini TTS voiceover generator
│   ├── clone_screen.dart      # ElevenLabs voice cloning
│   ├── history_screen.dart    # Saved audio history
│   └── settings_screen.dart   # API keys, server mode, guide
├── services/
│   ├── gemini_tts_service.dart   # Gemini TTS + PCM→WAV, server-mode aware
│   ├── elevenlabs_service.dart   # Cloning + TTS, server-mode aware
│   ├── api_key_store.dart        # Device-only key storage
│   ├── history_store.dart        # Audio files + history list
│   └── wav_utils.dart            # PCM (L16) → WAV conversion
└── widgets/common.dart        # SectionCard, snackbars
server/                        # Zero-dependency Node.js proxy + docs
scripts/prepare_android.py     # Android platform bootstrap for CI
.github/workflows/build-apk.yml# Auto-build APK → GitHub Releases
```

## 🔧 Tech Stack

Flutter 3 · Material 3 · Dart 3 · Gemini `2.5-flash-preview-tts` · ElevenLabs API v1 · audioplayers · record · share_plus · GitHub Actions CI

## ⭐ Support

If this app helps you make Bengali voiceovers, please **star the repo** and share it!

---

# বাংলা ভয়েস স্টুডিও — বাংলা টেক্সট-টু-স্পিচ ও ভয়েস ক্লোনিং অ্যাপ

আপনার বাংলা লেখাকে প্রাকৃতিক মানুষের কণ্ঠে রূপান্তর করুন — **Google Gemini TTS**-এর ৩০টি ভয়েস ও ১০টি স্টাইল প্রিসেট দিয়ে আনলিমিটেড বাংলা ভয়েসওভার, আর **ElevenLabs** দিয়ে নিজের কণ্ঠের ক্লোন বানিয়ে সেই কণ্ঠেই বাংলা পড়ান। সম্পূর্ণ ফ্রি ও ওপেন সোর্স Flutter অ্যাপ।

> **ডাউনলোড:** [Releases](https://github.com/prantakrmkr/Bangla-voice-studio/releases/latest) পেজ থেকে `bangla-voice-studio.apk` নামিয়ে যেকোনো Android ফোনে ইনস্টল করুন।

## ✨ ফিচার

| ফিচার | ইঞ্জিন | বিবরণ |
|---|---|---|
| বাংলা ভয়েসওভার | **Google Gemini TTS** (`gemini-2.5-flash-preview-tts`) | ৩০টি প্রাকৃতিক ভয়েস, ১০টি স্টাইল/আবেগ প্রিসেট (সংবাদ, বিজ্ঞাপন, গল্প…), WAV আউটপুট |
| ভয়েস ক্লোনিং | **ElevenLabs Instant Voice Clone** | ৬০ সেকেন্ড রেকর্ডিং বা অডিও ফাইল দিলেই তাৎক্ষণিক ক্লোন |
| ক্লোনড ভয়েসে TTS | ElevenLabs `eleven_v3` | আপনার ক্লোন করা কণ্ঠে বাংলা পড়া, MP3 আউটপুট |
| হিস্টোরি ও শেয়ার | — | সব অডিও ডিভাইসে সেভ; প্লে / শেয়ার / ডিলিট |
| 🌓 ডার্ক মোড, পূর্ণ বাংলা UI | — | লাইট / ডার্ক / সিস্টেম থিম |
| 🛡 সার্ভার মোড (ঐচ্ছিক) | Node.js প্রক্সি | ইউজারের **কোনো API key লাগে না** — টোকেন দিয়ে মাসিক কোটাসহ ব্যবহার |

> **কোটার বাস্তবতা:** অ্যাপে কোনো নিজস্ব সীমা নেই, তবে Google ও ElevenLabs-এর ফ্রি কোটা মেনে চলতে হবে। Gemini ফ্রি টিয়ারে প্রতিদিন বেশ বড় TTS কোটা, ElevenLabs ফ্রিতে মাসে ~১০,০০০ ক্যারেক্টার।

## 🚀 শুরু করুন

1. **API key নিন:** Gemini — [aistudio.google.com](https://aistudio.google.com) → *Get API key* (ফ্রি)। ElevenLabs — [elevenlabs.io](https://elevenlabs.io) → *API Keys* (ক্লোনিংয়ের জন্য Starter প্ল্যান ~$৫/মাস)।
2. **অ্যাপে বসান:** সেটিংস ট্যাবে key দিয়ে **টেস্ট** বাটনে যাচাই করুন — key শুধু আপনার ফোনেই সেভ থাকে।
3. **ভয়েসওভার বানান:** ভয়েসওভার ট্যাবে বাংলা লেখা দিন → ভয়েস ও স্টাইল বাছুন → তৈরি করুন।

APK নিজে বানাতে চাইলে:

```bash
git clone https://github.com/prantakrmkr/Bangla-voice-studio.git
cd Bangla-voice-studio
bash build_apk.sh
```

GitHub Actions প্রতি push-এ অটোমেটিক APK বিল্ড করে Releases-এ যোগ করে — নিজে কিছু করার দরকার নেই।

## 🛡 সার্ভার মোড (ব্যবহারকারীদের জন্য)

`server/server.js` — শূন্য ডিপেন্ডেন্সি Node.js প্রক্সি। আপনার API key সার্ভারেই থাকে, ব্যবহারকারী শুধু টোকেন দিয়ে ব্যবহার করে (প্রতি টোকেনে মাসিক ক্যারেক্টার কোটা, অটো রিসেট)। বিস্তারিত: [`server/README.md`](server/README.md) — Render/Railway/VPS-এ ৫ মিনিটে ডিপ্লয়।

---

## 🔍 Keywords

Bangla TTS · Bengali text-to-speech · Bangla voiceover app · Bengali TTS Android · Gemini TTS · Google Gemini text to speech Bangla · ElevenLabs voice cloning · Bangla voice clone · বাংলা ভয়েসওভার · বাংলা টেক্সট টু স্পিচ · বাংলা ভয়েস ক্লোন · বাংলা কণ্ঠস্বর · Flutter TTS app · AI voice generator Bangla · Bangla news anchor voice · Bengali speech synthesis · ফ্রি ভয়েসওভার অ্যাপ · Bangla audiobook maker · YouTube Bangla voiceover

## 📄 License

Released under the MIT License. Use the app freely — attribution appreciated.
