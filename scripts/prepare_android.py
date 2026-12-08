#!/usr/bin/env python3
"""
Bangla Voice Studio — Android প্ল্যাটফর্ম প্রস্তুতি
--------------------------------------------------
`flutter create .` চালিয়ে Android ফোল্ডার জেনারেট করে, তারপর:
  1. AndroidManifest.xml-এ INTERNET + RECORD_AUDIO পারমিশন যোগ
  2. অ্যাপের নাম (label) বাংলায় সেট
  3. minSdkVersion = 23

GitHub Actions ওয়ার্কফ্লো ও লোকাল `build_apk.sh` — দুটোই এটা ব্যবহার করে।
"""
import glob
import re
import subprocess
import sys

MIN_SDK = 23
LABEL = 'বাংলা ভয়েস স্টুডিও'
ORG = 'com.bangla_voice'
PROJECT = 'bangla_voice_studio'


def main() -> int:
    # ১) Android প্ল্যাটফর্ম জেনারেট (বিদ্যমান pubspec/lib অক্ষত থাকে)
    subprocess.run(
        ['flutter', 'create', '--org', ORG, '--project-name', PROJECT, '.'],
        check=True,
    )

    # ২) AndroidManifest.xml প্যাচ
    mf = 'android/app/src/main/AndroidManifest.xml'
    with open(mf, encoding='utf-8') as f:
        s = f.read()
    if 'RECORD_AUDIO' not in s:
        perms = ('<uses-permission android:name="android.permission.INTERNET"/>\n'
                 '    <uses-permission android:name="android.permission.RECORD_AUDIO"/>')
        s = s.replace('<application', perms + '\n    <application', 1)
    s = re.sub(r'android:label="[^"]*"', f'android:label="{LABEL}"', s, count=1)
    with open(mf, 'w', encoding='utf-8') as f:
        f.write(s)
    print('✓ AndroidManifest.xml: INTERNET + RECORD_AUDIO + label')

    # ৩) minSdk ২৩ (build.gradle ও build.gradle.kts দুটোই সাপোর্ট)
    for bg in glob.glob('android/app/build.gradle*'):
        with open(bg, encoding='utf-8') as f:
            s = f.read()
        s = re.sub(r'minSdk\s*=\s*\d+', f'minSdk = {MIN_SDK}', s)
        s = re.sub(r'minSdkVersion\s+\d+', f'minSdkVersion {MIN_SDK}', s)
        with open(bg, 'w', encoding='utf-8') as f:
            f.write(s)
        print(f'✓ {bg}: minSdk = {MIN_SDK}')

    print('✓ Android প্ল্যাটফর্ম প্রস্তুত — এবার `flutter build apk --release` চালান')
    return 0


if __name__ == '__main__':
    sys.exit(main())
