#!/usr/bin/env bash
# قالب 01 — تفريغ صوت أو فيديو لنص + ترجمة SRT
# الأداة: faster-whisper (مفتوح المصدر، MIT)
# التثبيت:  pip install faster-whisper
# الاستخدام: ./01-transcribe.sh <ملف صوت أو فيديو> [small|base|tiny] [ar|en]
set -euo pipefail

IN="${1:?الاستخدام: ./01-transcribe.sh <ملف> [small|base|tiny] [ar|en]}"
MODEL="${2:-small}"
LANG="${3:-ar}"

[ -f "$IN" ] || { echo "مش لاقي الملف: $IN"; exit 1; }
command -v ffmpeg >/dev/null 2>&1 || { echo "FFmpeg مش متثبت: sudo apt install ffmpeg"; exit 1; }
python3 -c "import faster_whisper" 2>/dev/null || { echo "faster-whisper مش متثبت: pip install faster-whisper"; exit 1; }

BASE="${IN%.*}"
DUR="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$IN")"

echo "== 1/2 تحويل الصوت لـ 16 كيلوهرتز مونو (الصيغة اللي الموديل بيطلبها) =="
ffmpeg -y -loglevel error -i "$IN" -vn -ac 1 -ar 16000 -c:a pcm_s16le "${BASE}_16k.wav"

echo "== 2/2 التفريغ بموديل $MODEL =="
python3 - "$MODEL" "$LANG" "$BASE" "$DUR" <<'PY'
import sys
from faster_whisper import WhisperModel

model_size, lang, base, dur = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4])
model = WhisperModel(model_size, device="cpu", compute_type="int8")
segments, info = model.transcribe(
    f"{base}_16k.wav",
    language=lang,
    vad_filter=True,
    condition_on_previous_text=False,   # بيمنع إعادة الجملة نفسها في التسجيلات الطويلة
)

def stamp(t):
    h, rem = divmod(t, 3600)
    m, s = divmod(rem, 60)
    return f"{int(h):02d}:{int(m):02d}:{s:06.3f}".replace(".", ",")

lines, last_end = [], 0.0
with open(f"{base}.srt", "w", encoding="utf-8") as f:
    for i, seg in enumerate(segments, 1):
        text = seg.text.strip()
        lines.append(text)
        last_end = seg.end
        f.write(f"{i}\n{stamp(seg.start)} --> {stamp(seg.end)}\n{text}\n\n")

with open(f"{base}.txt", "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")

print(f"اللغة: {info.language} (ثقة {info.language_probability:.2f})")
print(f"عدد المقاطع: {len(lines)} — مدة الصوت {dur:.1f} ثانية، آخر مقطع عند {last_end:.1f}")

# فحص سلامة النتيجة قبل ما نقول خلص
if last_end > dur + 1:
    print("تحذير: آخر مقطع بعد نهاية الصوت — النتيجة مش طبيعية، أعد التفريغ أو جرّب موديل أكبر")
if dur > 30 and last_end < dur * 0.5:
    print("تحذير: التفريغ غطى أقل من نص الصوت — راجع الملف أو جرّب موديل أكبر")
if not lines:
    print("تحذير: مفيش كلام اتفرّغ من الملف")
PY

echo "خلص: ${BASE}.srt + ${BASE}.txt + ${BASE}_16k.wav"
