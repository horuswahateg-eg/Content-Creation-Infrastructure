#!/usr/bin/env bash
# قالب 01 — تفريغ صوت أو فيديو لنص + ملف SRT
#
# المحرك: whisper.cpp أولًا (خفيف، مناسب للموبايل)، ولو مش موجود يرجع لـ faster-whisper.
# التثبيت على الموبايل: bash Templates/00-termux-setup.sh
# التثبيت على الكمبيوتر:   pip install faster-whisper   (أو whisper.cpp لو بنيته)
#
# الاستخدام: bash 01-transcribe.sh <ملف صوت أو فيديو> [small|base|tiny] [ar|en]
# مثال:      bash 01-transcribe.sh voice.m4a small ar
#
# متغيرات اختيارية:
#   WHISPER_ENGINE=cpp|fw   تختار المحرك بنفسك بدل الاختيار التلقائي
#   WHISPER_CPP_BIN=/path   مسار whisper-cli لو مش في مكان معروف
#   WHISPER_MODEL_DIR=/dir  مكان موديلات whisper.cpp
#   THREADS=4               عدد الأنوية
#   GLOSSARY=0              توقف تصحيح الأسماء التجارية
#   GLOSSARY_FILE=/path     ملف تصحيحات تاني غير Templates/glossary-ar.txt
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib-env.sh"

IN="${1:-}"
MODEL="${2:-small}"
LANG_CODE="${3:-ar}"
ENGINE="${WHISPER_ENGINE:-auto}"

[ -n "$IN" ] || die "الاستخدام: bash 01-transcribe.sh <ملف صوت أو فيديو> [small|base|tiny] [ar|en]"

say "== فحص البيئة ($PLATFORM) =="
need_ffmpeg

[ -f "$IN" ] || die "مش لاقي الملف: $IN"
[ -r "$IN" ] || die "الملف موجود بس مش مقروء: $IN"

DUR="$(media_duration "$IN")" || die "مش قادر أقرأ مدة الملف — يمكن يكون تالف أو مش صوت/فيديو: $IN"
case "$DUR" in 0|0.0|0.00|'') die "مدة الملف صفر — مفيش صوت أفرّغه: $IN" ;; esac
DUR_INT="${DUR%.*}"

case "$MODEL" in
  tiny|base|small|medium|large-v1|large-v2|large-v3|large) ;;
  *) die "اسم موديل مش معروف: $MODEL — المتاح: tiny, base, small (و medium/large على الكمبيوتر بس)" ;;
esac

if [ "$IS_TERMUX" = 1 ]; then
  case "$MODEL" in
    medium|large|large-v1|large-v2|large-v3)
      die "موديل $MODEL مش هينفع على الموبايل: محتاج رام أكبر من المتاح (بيوصل ٢.٥ جيجا وأكتر لوحده). على الموبايل استخدم small أو base أو tiny."
      ;;
  esac
fi

# --- اختيار المحرك ---
CPP_BIN=""
CPP_MODEL=""
if [ "$ENGINE" != "fw" ]; then
  if CPP_BIN="$(whisper_cpp_bin)"; then
    if CPP_MODEL="$(whisper_cpp_model "$MODEL")"; then
      :
    else
      CPP_MODEL=""
    fi
  else
    CPP_BIN=""
  fi
fi

if [ "$ENGINE" = "auto" ]; then
  if [ -n "$CPP_BIN" ] && [ -n "$CPP_MODEL" ]; then
    ENGINE="cpp"
  elif fw_available; then
    ENGINE="fw"
  elif [ -n "$CPP_BIN" ] && [ -z "$CPP_MODEL" ]; then
    die "لقيت whisper.cpp في $CPP_BIN بس مفيش موديل ggml-$MODEL.bin. نزّله بـ: bash Templates/00-termux-setup.sh --model $MODEL"
  else
    die "مفيش محرك تفريغ متاح. على الموبايل: bash Templates/00-termux-setup.sh — على الكمبيوتر: pip install faster-whisper (أو ابنِ whisper.cpp)"
  fi
fi

if [ "$ENGINE" = "cpp" ]; then
  [ -n "$CPP_BIN" ] || die "طلبت whisper.cpp ومش لاقيه. حدد المسار: WHISPER_CPP_BIN=/path/to/whisper-cli"
  [ -n "$CPP_MODEL" ] || die "مفيش موديل ggml-$MODEL.bin لمحرك whisper.cpp. نزّله: bash Templates/00-termux-setup.sh --model $MODEL"
  say "المحرك: whisper.cpp ($CPP_BIN)"
  say "الموديل: $CPP_MODEL"
else
  fw_available || die "طلبت faster-whisper وهو مش متثبت: pip install faster-whisper"
  say "المحرك: faster-whisper"
  say "الموديل: $MODEL (بيتنزّل أول مرة لوحده)"
fi

case "$MODEL" in
  tiny)        NEED_MEM=500 ;;
  base)        NEED_MEM=700 ;;
  small)       NEED_MEM=1300 ;;
  medium)      NEED_MEM=2500 ;;
  *)           NEED_MEM=3500 ;;
esac
require_mem "$NEED_MEM" "التفريغ بموديل $MODEL"
require_disk 200 "$(dirname "$IN")" "ملفات التفريغ"

# --- التحويل ---
BASE="${IN%.*}"
[ "$BASE" = "$IN" ] && BASE="${IN}_out"
TMP_WAV="${BASE}_16k.wav"

say "== 1/3 تحويل الصوت لـ 16 كيلوهرتز مونو (الصيغة اللي كل المحركات بتطلبها) =="
if ! ffmpeg -y -loglevel error -i "$IN" -vn -ac 1 -ar 16000 -c:a pcm_s16le "$TMP_WAV"; then
  die "FFmpeg فشل في تحويل الصوت. غالبًا الملف مش صوت/فيديو سليم أو مشفّر."
fi
[ -s "$TMP_WAV" ] || die "ملف الصوت المحوّل طلع فاضي — مفيش صوت في المدخل."

# --- التفريغ ---
say "== 2/3 التفريغ بموديل $MODEL (لغة: $LANG_CODE) =="
if [ -n "${THREADS:-}" ]; then
  :
elif [ "$IS_TERMUX" = 1 ]; then
  THREADS=4            # على الموبايل ٤ أنوية أهدى وأبرد من استخدام الكل
else
  THREADS=$(nproc 2>/dev/null || echo 4)
fi
START=$SECONDS

if [ "$ENGINE" = "cpp" ]; then
  if ! "$CPP_BIN" -m "$CPP_MODEL" -f "$TMP_WAV" -l "$LANG_CODE" -t "$THREADS" \
        -osrt -otxt -of "$BASE"; then
    die "whisper.cpp فشل. جرّب: موديل أصغر (base/tiny)، أو THREADS أقل، أو شوف الرسالة فوق."
  fi
else
  if ! python3 - "$MODEL" "$LANG_CODE" "$TMP_WAV" "$BASE" <<'PY'
import sys
from faster_whisper import WhisperModel

model_size, lang, wav, base = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4]
model = WhisperModel(model_size, device="cpu", compute_type="int8")
segments, info = model.transcribe(
    wav,
    language=lang,
    vad_filter=True,
    condition_on_previous_text=False,   # بيمنع إعادة الجملة نفسها في التسجيلات الطويلة
)

def stamp(t):
    h, rem = divmod(t, 3600)
    m, s = divmod(rem, 60)
    return f"{int(h):02d}:{int(m):02d}:{s:06.3f}".replace(".", ",")

lines = []
with open(f"{base}.srt", "w", encoding="utf-8") as f:
    for i, seg in enumerate(segments, 1):
        text = seg.text.strip()
        lines.append(text)
        f.write(f"{i}\n{stamp(seg.start)} --> {stamp(seg.end)}\n{text}\n\n")
with open(f"{base}.txt", "w", encoding="utf-8") as f:
    f.write("\n".join(lines) + "\n")
print(f"اللغة: {info.language} (ثقة {info.language_probability:.2f}) — عدد المقاطع: {len(lines)}")
PY
  then
    die "faster-whisper فشل. غالبًا الموديل مش قادر ينزل أو الرام مش كفاية. شوف الرسالة فوق."
  fi
fi

ELAPSED=$(( SECONDS - START ))

# --- التحقق من النتيجة قبل ما نقول خلص ---
say "== 3/3 التحقق من النتيجة =="
[ -s "$BASE.srt" ] || die "مفيش ملف SRT — مفيش كلام اتفرّغ من الملف. يمكن الصوت موسيقى أو ساكت أو ضعيف جدًا. مفيش نتيجة أقولك إنها جاهزة."
[ -s "$BASE.txt" ] || die "مفيش ملف TXT — التفريغ منجحش."

SRT_LINES=$(grep -cE '^[0-9]+$' "$BASE.srt" 2>/dev/null || true)
[ -n "$SRT_LINES" ] || SRT_LINES=0
[ "$SRT_LINES" -gt 0 ] || die "ملف الترجمة فاضي — مفيش كلام اتفرّغ. يمكن الصوت ضعيف أو فيه ضوضاء بس."

LAST_TS=$(grep -oE '^[0-9]{2}:[0-9]{2}:[0-9]{2},[0-9]{3}' "$BASE.srt" | tail -n 1)
LAST_SEC=0
if [ -n "$LAST_TS" ]; then
  h="${LAST_TS%%:*}"; r="${LAST_TS#*:}"; m="${r%%:*}"; s="${r#*:}"; s="${s%%,*}"
  LAST_SEC=$(( 10#$h * 3600 + 10#$m * 60 + 10#$s ))
fi

if [ "$LAST_SEC" -gt $(( DUR_INT + 1 )) ]; then
  die "النتيجة مش سليمة: آخر مقطع عند ${LAST_SEC} ثانية والملف طوله ${DUR_INT} ثانية. دي علامة إن الموديل بيعيد الكلام على نفسه. جرّب موديل أصغر أو أعد التفريغ. الملفات موجودة بس متعتمدش عليها: $BASE.srt"
fi
if [ "$DUR_INT" -gt 30 ] && [ "$LAST_SEC" -lt $(( DUR_INT / 2 )) ]; then
  die "النتيجة ناقصة: التفريغ غطى ${LAST_SEC} ثانية من ${DUR_INT} ثانية. راجع الصوت أو جرّب موديل أكبر. الملفات موجودة بس متعتمدش عليها: $BASE.srt"
fi

# --- تصحيح الأسماء التجارية ---
if [ "${GLOSSARY:-1}" != "0" ]; then
  say "== تصحيح الأسماء التجارية من ملف glossary =="
  for f in "$BASE.txt" "$BASE.srt"; do
    if apply_glossary "$f"; then
      say "$(basename "$f"): ${GLOSS_REPLACED} تصحيح من ${GLOSS_RULES_HIT} قاعدة ($GLOSS_FILE_USED)"
    else
      warn "مش قادر أطبّق التصحيحات على $f — الملف زي ما هو."
    fi
  done
else
  say "تصحيح الأسماء متوقف (GLOSSARY=0)."
fi

# --- الملخص ---
FACTOR_H=""
if [ "$DUR_INT" -gt 0 ]; then
  FACTOR_H="$(( ELAPSED * 100 / DUR_INT ))"
fi

say ""
say "خلص."
say "الملفات:"
say "  $BASE.srt   (ترجمة)"
say "  $BASE.txt   (نص)"
say "  $TMP_WAV   (صوت 16 كيلوهرتز)"
say "المدة: ${DUR_INT} ثانية — زمن المعالجة: ${ELAPSED} ثانية — عدد المقاطع: ${SRT_LINES}"
if [ -n "$FACTOR_H" ]; then
  say "السرعة: ${ELAPSED} ثانية معالجة لكل ${DUR_INT} ثانية صوت (×$(( FACTOR_H / 100 )).$(printf '%02d' $(( FACTOR_H % 100 ))))"
fi
say "راجع السطور بإيدك قبل النشر — الموديل الصغير بيغلط في كلمة أو اتنين."
