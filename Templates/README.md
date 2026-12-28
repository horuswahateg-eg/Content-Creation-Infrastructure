# Templates — القوالب

| الملف | بيعمل إيه | المدخل | المخرج |
|---|---|---|---|
| `00-termux-setup.sh` | تجهيز مرة واحدة على Termux: ffmpeg، خط عربي، whisper.cpp، الموديل | — | — |
| `lib-env.sh` | فحص البيئة المشترك (مش بيتشغل لوحده) | — | — |
| `glossary-ar.txt` | تصحيحات الأسماء التجارية، سطر لكل تصحيح `غلط => صح` | — | — |
| `01-transcribe.sh` | تفريغ صوت أو فيديو لنص + ترجمة | ملف صوت/فيديو | `.srt` + `.txt` + نسخة 16 كيلوهرتز |
| `02-burn-subtitles-reels.sh` | حرق الترجمة على فيديو 1080x1920 | فيديو + `.srt` | فيديو بترجمة محروقة |
| `03-clean-voiceover.sh` | تنظيف الصوت وتطبيع المستوى | تسجيل خام | `.wav` 48 كيلوهرتز + نسخة 16 كيلوهرتز |
| `04-remove-background.sh` | إزالة خلفية صورة أو مجلد | صورة أو مجلد | PNG بخلفية شفافة |

## على الموبايل (Termux)

```bash
bash Templates/00-termux-setup.sh
```

```bash
bash Templates/03-clean-voiceover.sh ~/storage/downloads/raw.m4a
```

```bash
bash Templates/01-transcribe.sh ~/storage/downloads/raw_16k.wav small ar
```

```bash
bash Templates/02-burn-subtitles-reels.sh ~/storage/downloads/clip.mp4 ~/storage/downloads/raw.srt ~/storage/downloads/final.mp4
```

`04-remove-background.sh` على الموبايل بيشتغل مع الخلفيات السادة بس:

```bash
FLAT_BG=1 bash Templates/04-remove-background.sh ~/storage/downloads/product.png
```

## على الكمبيوتر

نفس الأوامر، بس التثبيت مختلف:

```bash
sudo apt install ffmpeg && pip install faster-whisper "rembg[cli]"
```

## قاعدة واحدة في كل القوالب

كل قالب بيفحص البيئة قبل ما يبدأ: الأدوات، فلاتر FFmpeg، الرام، المساحة، الخط. لو حاجة ناقصة بيوقف ويقول السبب وأمر التثبيت. مفيش قالب بيكمل وينتج ملف ناقص من غير ما يقول.

## تصحيح الأسماء

`glossary-ar.txt` بيتطبق تلقائيًا بعد التفريغ وقبل حرق الترجمة. سطر لكل تصحيح:

```
غلط => صح
```

الملف فاضي وعليه أمثلة متعلّمة بـ `#`. لإيقاف التصحيح في أي تشغيل: `GLOSSARY=0`.
