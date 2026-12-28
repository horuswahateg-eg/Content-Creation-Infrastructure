# Visuals — الصور

أدوات مساندة، مش قوالب. القالب 04 (`Templates/04-remove-background.sh`) بيستخدم rembg. كل حاجة هنا متحققة يوم **2026-12-28**.

| الأداة | بتعمل إيه | الترخيص | آخر تحديث |
|---|---|---|---|
| [ComfyUI](https://github.com/Comfy-Org/ComfyUI) | توليد صور محلي بخطوات محفوظة | GPL-3.0 | 2026-12-28 |
| [diffusers](https://github.com/huggingface/diffusers) | مكتبة توليد صور وفيديو بالبايثون | Apache-2.0 | 2026-12-28 |
| [rembg](https://github.com/danielgatis/rembg) | إزالة خلفية الصور | MIT | 2026-12-26 |
| [backgroundremover](https://github.com/nadermx/backgroundremover) | إزالة خلفية الفيديو | MIT | 2026-07-10 |
| [Upscayl](https://github.com/upscayl/upscayl) | تكبير الصور بواجهة سهلة | AGPL-3.0 | 2026-12-28 |
| [OpenCV](https://github.com/opencv/opencv) | معالجة صور وفيديو بالكود | Apache-2.0 | 2026-12-26 |

**تحذير:** توليد الصور وإزالة الخلفية محتاجين معالج قوي (GPU أحسن). على CPU الموضوع بطيء.

```bash
pip install "rembg[cli]"             # القالب 04
pip install diffusers transformers accelerate torch
pip install opencv-python
```
