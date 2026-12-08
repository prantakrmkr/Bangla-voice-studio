#!/usr/bin/env python3
"""
Bangla Voice Studio — Android প্ল্যাটফর্ম প্রস্তুতি
--------------------------------------------------
`flutter create .` চালিয়ে Android ফোল্ডার জেনারেট করে, তারপর:
  1. AndroidManifest.xml-এ INTERNET + RECORD_AUDIO পারমিশন যোগ
  2. অ্যাপের নাম (label) বাংলায় সেট
  3. minSdkVersion = 23
  4. NDK ভার্সন: মেশিনে আগে থেকে ইনস্টল করা NDK থাকলে সেটাই পিন করে —
     CI-তে ~১ গিগাবাইটের NDK ডাউনলোড এড়া যায় (ডাউনলোড মাঝপথে
     ভেঙে গেলে বিল্ড ফেল করত)

GitHub Actions ওয়ার্কফ্লো ও লোকাল `build_apk.sh` — দুটোই এটা ব্যবহার করে।
"""
import glob
import os
import re
import subprocess
import sys

MIN_SDK = 23
LABEL = 'বাংলা ভয়েস স্টুডিও'
ORG = 'com.bangla_voice'
PROJECT = 'bangla_voice_studio'


def installed_ndk_version():
    """ANDROID_HOME/ndk/ এর নিচে সর্বোচ্চ ভার্সনের ইনস্টল করা NDK খোঁজা"""
    sdk = os.environ.get('ANDROID_HOME') or os.environ.get('ANDROID_SDK_ROOT') or ''
    versions = []
    for path in glob.glob(os.path.join(sdk, 'ndk', '*')):
        ver = os.path.basename(path)
        if re.fullmatch(r'\d+(\.\d+)*', ver):
            versions.append(tuple(int(p) for p in ver.split('.')))
    if not versions:
        return None
    return '.'.join(str(p) for p in max(versions))


def pin_ndk():
    """Gradle-এ ndkVersion পিন করা, যাতে sdkmanager NDK ডাউনলোড না করে"""
    ver = installed_ndk_version()
    if not ver:
        print('• ইনস্টল করা NDK পাওয়া যায়নি — Flutter-এর ডিফল্ট ndkVersion ব্যবহার হবে')
        return
    for bg in glob.glob('android/app/build.gradle*'):
        with open(bg, encoding='utf-8') as f:
            s = f.read()
        # দুই ফরম্যাটই ধরা হয়: `ndkVersion = flutter.ndkVersion` (KTS) ও
        # `ndkVersion flutter.ndkVersion` (Groovy), এবং হার্ডকোডেড ভার্সন
        new = re.sub(
            r'ndkVersion\s*=?\s*(?:flutter\.ndkVersion|"[^"]*")',
            'ndkVersion = "%s"' % ver,
            s,
        )
        if new != s:
            with open(bg, 'w', encoding='utf-8') as f:
                f.write(new)
            print('✓ %s: ndkVersion = %s (মেশিনে ইনস্টল করা — ডাউনলোড হবে না)' % (bg, ver))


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

    # ৪) NDK ভার্সন পিন (ইনস্টল করা থাকলে)
    pin_ndk()

    print('✓ Android প্ল্যাটফর্ম প্রস্তুত — এবার `flutter build apk --release` চালান')
    return 0


if __name__ == '__main__':
    sys.exit(main())
