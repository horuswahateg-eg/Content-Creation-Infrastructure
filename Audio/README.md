# Audio — الصوت

أدوات مساندة، مش قوالب. القوالب في `Templates/` (01 للتفريغ و03 للتنظيف). كل حاجة هنا مفتوحة المصدر ومتحققة يوم **2026-12-28**.

| الأداة | بتعمل إيه | الترخيص | آخر تحديث |
|---|---|---|---|
| [Whisper](https://github.com/openai/whisper) | تفريغ الكلام لنص (المرجع الأصلي) | MIT | 2026-08-31 |
| [faster-whisper](https://github.com/SYSTRAN/faster-whisper) | نفس الدقة وأسرع، شغال على CPU | MIT | 2026-12-21 |
| [whisper.cpp](https://github.com/ggml-org/whisper.cpp) | نسخة C++ خفيفة | MIT | 2026-12-11 |
| [piper](https://github.com/OHF-Voice/piper1-gpl) | تحويل النص لصوت، فيه أصوات عربية | GPL-3.0 | 2026-12-26 |
| [DeepFilterNet](https://github.com/Rikorose/DeepFilterNet) | إزالة ضوضاء التسجيل | MIT أو Apache-2.0 | 2026-11-06 |
| [pedalboard](https://github.com/spotify/pedalboard) | فلترة وتطبيع بالبايثون | GPL-3.0 | 2026-11-09 |
| [Audacity](https://github.com/audacity/audacity) | تحرير صوت يدوي | GPL-3.0 | 2026-12-28 |

**التثبيت:**
```bash
pip install faster-whisper          # اللي بنستخدمه في القالب 01
pip install piper-tts               # للأصوات: نزّل ملف .onnx و.onnx.json من huggingface.co/rhasspy/piper-voices
pip install deepfilternet pedalboard
sudo apt install audacity
```
