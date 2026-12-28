# Video_Automation — المونتاج والإنتاج

أدوات مساندة، مش قوالب. القالب 02 (`Templates/02-burn-subtitles-reels.sh`) بيستخدم FFmpeg. كل حاجة متحققة يوم **2026-12-28**.

| الأداة | بتعمل إيه | الترخيص | آخر تحديث |
|---|---|---|---|
| [FFmpeg](https://github.com/FFmpeg/FFmpeg) | كل معالجة الصوت والفيديو، وحرق الترجمة | LGPL-2.1+ (وأجزاء GPL-2.0+) | 2026-12-28 |
| [MoviePy](https://github.com/Zulko/moviepy) | مونتاج بالبايثون | MIT | 2026-08-26 |
| [OpenTimelineIO](https://github.com/AcademySoftwareFoundation/OpenTimelineIO) | ملف تايم لاين يتبادل بين الأدوات | Apache-2.0 | 2026-12-18 |
| [SubtitleEdit](https://github.com/SubtitleEdit/subtitleedit) | تحرير ومزامنة الترجمات | MIT | 2026-12-28 |
| [Shotcut](https://github.com/mltframework/shotcut) | محرر فيديو بواجهة | GPL-3.0 | 2026-12-28 |
| [LosslessCut](https://github.com/mifi/lossless-cut) | قص سريع من غير إعادة ترميز | GPL-2.0 | 2026-12-16 |
| [HandBrake](https://github.com/HandBrake/HandBrake) | ضغط وتحويل الصيغ | GPL-2.0 | 2026-12-28 |

**لازم تتأكد إن الـ FFmpeg عندك مبني بـ libass** قبل القالب 02:
```bash
ffmpeg -hide_banner -buildconf | grep libass
```
لو مفيش سطر فيه libass، نزّل نسخة كاملة من ffmpeg.org أو من مدير الحزم بتاع النظام.
