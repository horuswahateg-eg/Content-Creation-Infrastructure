# Templates — القوالب الأربعة

| القالب | المدخل | المخرج |
|---|---|---|
| `01-transcribe.sh` | ملف صوت أو فيديو | `.srt` + `.txt` + نسخة 16 كيلوهرتز |
| `02-burn-subtitles-reels.sh` | فيديو + `.srt` | فيديو 1080x1920 بترجمة محروقة |
| `03-clean-voiceover.sh` | تسجيل خام | `.wav` 48 كيلوهرتز منضف + نسخة 16 كيلوهرتز |
| `04-remove-background.sh` | صورة أو مجلد | PNG بخلفية شفافة |

```bash
chmod +x Templates/*.sh

./Templates/03-clean-voiceover.sh raw.m4a
./Templates/01-transcribe.sh raw_clean.wav small ar
./Templates/02-burn-subtitles-reels.sh clip.mp4 raw_clean.srt final.mp4
./Templates/04-remove-background.sh images/
```

كل قالب بيوقف ويقولك اسم الأداة الناقصة وأمر تثبيتها، مش بيكمل بنتيجة ناقصة.

القوالب دي بتشتغل على كمبيوتر أو GitHub Actions، مش على موبايل أندرويد.
