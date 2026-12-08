#!/usr/bin/env bash
# লোকাল মেশিনে APK বানানোর স্ক্রিপ্ট (Flutter SDK ইনস্টল থাকতে হবে)
# ব্যবহার:  bash build_apk.sh
set -e
cd "$(dirname "$0")"

echo "১/৩ — Android প্ল্যাটফর্ম প্রস্তুতি (পারমিশন, minSdk, অ্যাপ নাম)…"
python3 scripts/prepare_android.py

echo "২/৩ — ডিপেন্ডেন্সি ইনস্টল…"
flutter pub get

echo "৩/৩ — রিলিজ APK বিল্ড…"
flutter build apk --release

echo ""
echo "✅ APK তৈরি: build/app/outputs/flutter-apk/app-release.apk"
