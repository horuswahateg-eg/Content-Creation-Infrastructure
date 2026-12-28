# Scripts — الأفكار والبحث والسكربت والترجمة

أدوات مساندة، مش قوالب. القوالب في `Templates/`. كل حاجة هنا مفتوحة المصدر ومتحققة من صفحتها يوم **2026-12-28**.

| الأداة | بتعمل إيه | الترخيص | آخر تحديث |
|---|---|---|---|
| [ollama](https://github.com/ollama/ollama) | تشغيل موديل لغوي محلي بأمر واحد، للأفكار والسكربت | MIT | 2026-12-28 |
| [llm](https://github.com/simonw/llm) | سطر أوامر للموديلات + قوالب برومبت محفوظة | Apache-2.0 | 2026-12-14 |
| [SearXNG](https://github.com/searxng/searxng) | محرك بحث على جهازك من غير مفتاح API | AGPL-3.0 | 2026-12-26 |
| [trafilatura](https://github.com/adbar/trafilatura) | استخراج نص المقالة من صفحة ويب نضيف | Apache-2.0 | 2026-12-28 |
| [yt-dlp](https://github.com/yt-dlp/yt-dlp) | تنزيل صوت وفيديو كمادة خام | Unlicense | 2026-12-26 |
| [LibreTranslate](https://github.com/LibreTranslate/LibreTranslate) | ترجمة على جهازك بـ API محلي | AGPL-3.0 | 2026-12-26 |
| [argos-translate](https://github.com/argosopentech/argos-translate) | ترجمة أوفلاين جوه سكربت بايثون | MIT | 2026-11-28 |

**أوامر التثبيت السريعة:**
```bash
curl -fsSL https://ollama.com/install.sh | sh    # ollama
pip install llm trafilatura yt-dlp argostranslate
docker run -d --name searxng -p 8080:8080 searxng/searxng
pip install libretranslate && libretranslate --load-only en,ar
```
