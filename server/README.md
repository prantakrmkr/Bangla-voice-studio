# Bangla Voice Studio — Backend Proxy Server

আপনার API key নিরাপদে সার্ভারে রাখার ব্যাকএন্ড প্রক্সি।
অ্যাপ কোনো key জানে না — শুধু টোকেন দিয়ে এই সার্ভারে কল করে।

## কী আছে

| Endpoint | কাজ |
|---|---|
| `POST /api/tts` | Gemini TTS (voiceover) — `{text, voice, token}` → `{audio (base64 PCM), mimeType, rate}` |
| `GET /api/voices?token=` | ক্লোনড ভয়েস লিস্ট |
| `POST /api/clone/add` | ভয়েস ক্লোন — `{name, audioBase64, token}` |
| `POST /api/clone/tts` | ক্লোনড ভয়েসে TTS — `{voiceId, text, model, token}` → `{audio (base64 MP3)}` |
| `GET /api/quota?token=` | ইউজারের মাসিক কোটা `{used, limit}` |
| `POST /api/admin/token` | টোকেন তৈরি (শুধু অ্যাডমিন) — `{adminKey, name, limitChars}` |

- **কোটা সিস্টেম**: প্রতি টোকেনে মাসিক ক্যারেক্টার লিমিট (default ৫০,০০০), প্রতি মাসে অটো রিসেট।
  প্রয়োজনে `limitChars` বাড়িয়ে/কমিয়ে টোকেন দিন।
- **স্টোরেজ**: `data/tokens.json` — শূন্য ডেটাবেস, শুধু একটা ফাইল।
- **শূন্য ডিপেন্ডেন্সি**: Node.js ≥ 18, `npm install` লাগবে না।

## লোকাল টেস্ট

```bash
GEMINI_API_KEY=AIza... ELEVEN_API_KEY=sk_... ADMIN_KEY=amake-ekta-secret-din node server.js
# টোকেন তৈরি:
curl -X POST http://localhost:8787/api/admin/token \
  -H 'Content-Type: application/json' \
  -d '{"adminKey":"amake-ekta-secret-din","name":"user1"}'
```

## টোকেন তৈরি ও ব্যবহার

1. অ্যাডমিন হিসেবে `POST /api/admin/token` কল করে টোকেন বানান
   (`limitChars` দিয়ে মাসিক ক্যারেক্টার লিমিট ঠিক করুন)
2. টোকেনটা ব্যবহারকারীকে দিন (ইমেইল/WhatsApp) — সে অ্যাপের Settings → "সার্ভার মোড" ট্যাবে বসাবে
3. শেষ! ব্যবহারকারী কোনো API key ছাড়াই অ্যাপ চালাবে

## ডিপ্লয় (৫ মিনিট)

### বিকল্প ১: Render.com (ফ্রি টিয়ার আছে)
1. এই ফোল্ডারটা GitHub-এ push করুন
2. Render → New → Web Service → repo সিলেক্ট
3. Environment variables: `GEMINI_API_KEY`, `ELEVEN_API_KEY`, `ADMIN_KEY`, `PORT=10000`
4. Deploy → ওয়েব অ্যাপের Settings-এ `https://your-app.onrender.com` বসান

### বিকল্প ২: Railway / Fly.io
একই ভাবে — Start command: `node server.js`

### বিকল্প ৩: নিজের VPS (Ubuntu)
```bash
scp -r bangla_voice_studio_server/ user@server:/opt/bvs
ssh user@server
cd /opt/bvs
# env ফাইল:
cat > /etc/bvs.env <<'EOF'
GEMINI_API_KEY=AIza...
ELEVEN_API_KEY=sk_...
ADMIN_KEY=অন্য কেউ না জানে এমন কিছু
FREE_MONTHLY_CHARS=50000
EOF
# systemd সার্ভিস:
cat > /etc/systemd/system/bvs.service <<'EOF'
[Unit]
Description=BVS Proxy
After=network.target
[Service]
EnvironmentFile=/etc/bvs.env
WorkingDirectory=/opt/bvs
ExecStart=/usr/bin/node server.js
Restart=always
[Install]
WantedBy=multi-user.target
EOF
systemctl enable --now bvs
```
Nginx/Caddy দিয়ে HTTPS দিন — অ্যাপের PWA HTTPS ছাড়া সার্ভার কল করতে সমস্যা করতে পারে।

## নিরাপত্তা নোট

- key কখনো কোডে/git-এ রাখবেন না — সবসময় environment variable
- `ADMIN_KEY` শক্ত রাখুন — এটা দিয়েই টোকেন (মানে আপনার বিল) বানানো যায়
- CORS এখন `*` — শুধু আপনার অ্যাপ ডোমেইনে সীমাবদ্ধ করতে চাইলে `server.js`-এ
  `Access-Control-Allow-Origin` বদলে দিন
- বডি সাইজ লিমিট ৬০MB (অডিও স্যাম্পল আপলোডের জন্য)

## খরচ হিসাব (কেন কোটা দরকার)

Gemini TTS ফ্রি টিয়ারে দিনে সীমিত রিকোয়েস্ট, পেইডে ~$০.৩০/১M ক্যারেক্টার (আনুমানিক)।
ElevenLabs ফ্রিতে মাসে ১০K ক্যারেক্টার, Starter $৫/মাসে ৩০K।
তাই ইউজারকে যা কোটা দেবেন, সেটা আপনার প্ল্যানের মধ্যে রাখুন — নইলে লস হবে।
