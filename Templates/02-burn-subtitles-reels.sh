#!/usr/bin/env bash
# قالب 02 — حرق الترجمة على فيديو بمقاس ريلز عمودي 1080x1920
#
# الأداة: FFmpeg مبني بـ libass (نسخة pkg في Termux فيها libass، ونسخ لينكس العادية كمان).
# ملاحظة: MarginV محسوب بوحدات الترجمة (الارتفاع الافتراضي 288)، فـ 40 = حوالي 270 بكسل من تحت على فيديو 1920.
#
# الاستخدام: bash 02-burn-subtitles-reels.sh <فيديو> <ملف.srt> [ملف الخروج]
# مثال:      bash 02-burn-subtitles-reels.sh clip.mp4 subs.srt final.mp4
#
# متغيرات اختيارية:
#   FONT="Amiri"     اسم الخط (لازم يكون متثبت على الجهاز)
#   FONT_SIZE=14     حجم الخط بوحدات الترجمة
#   MARGIN_V=40      المسافة من تحت
#   PRESET=veryfast  إعداد ضغط x264 (أسرع على الموبايل)
#   CRF=20           الجودة
#   GLOSSARY=0       توقف تصحيح الأسماء التجارية قبل الحرق
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib-env.sh"

IN="${1:-}"
SRT="${2:-}"
OUT="${3:-}"
[ -n "$IN" ] || die "الاستخدام: bash 02-burn-subtitles-reels.sh <فيديو> <ملف.srt> [ملف الخروج]"
[ -n "$SRT" ] || die "لازم تحدد ملف الترجمة .srt"

say "== فحص البيئة ($PLATFORM) =="
need_ffmpeg
need_filter subtitles "حرق الترجمة"

[ -f "$IN" ] || die "مش لاقي الفيديو: $IN"
[ -f "$SRT" ] || die "مش لاقي الترجمة: $SRT"
[ -s "$SRT" ] || die "ملف الترجمة فاضي: $SRT"

BUILDCONF=$(ffmpeg -hide_banner -buildconf 2>/dev/null) || true
if ! grep -q libass <<< "$BUILDCONF"; then
  die "الـ FFmpeg اللي عندك مش مبني بـ libass، فمش هيقدر يحرق الترجمة. على الموبايل: pkg install ffmpeg. على الكمبيوتر: نزّل نسخة كاملة من ffmpeg.org."
fi
say "FFmpeg فيه libass — تمام"

DUR="$(media_duration "$IN")" || die "مش قادر أقرأ مدة الفيديو — يمكن يكون تالف: $IN"
DUR_INT="${DUR%.*}"

# --- الخط ---
if [ -n "${FONT:-}" ]; then
  FAMILIES=$(fc-list --format '%{family}\n' 2>/dev/null | tr ',' '\n')
  if command -v fc-list >/dev/null 2>&1 && ! grep -Fqix "$FONT" <<< "$FAMILIES"; then
    die "الخط اللي طلبته مش متثبت على الجهاز: $FONT. على الموبايل شغّل: bash Templates/00-termux-setup.sh"
  fi
else
  if FONT="$(pick_font "Amiri" "Noto Naskh Arabic" "Noto Sans Arabic" "Noto Kufi Arabic" "DejaVu Sans")"; then
    :
  else
    FONT="DejaVu Sans"
    warn "مش لاقي خط عربي معروف. هستخدم \"DejaVu Sans\" وهعتمد على بديل من نظام الخطوط. لو الترجمة عربية ومطلعتش كويس: bash Templates/00-termux-setup.sh"
  fi
fi
say "الخط: $FONT"

if has_arabic "$SRT"; then
  if ! has_arabic_font; then
    die "الترجمة فيها نص عربي ومفيش أي خط عربي متثبت على الجهاز، يعني هتطلع مربعات. ثبّت الخط: bash Templates/00-termux-setup.sh"
  fi
fi

# --- تصحيح الأسماء التجارية على نسخة مؤقتة (ملفك الأصلي مبيتغيرش) ---
WORK="$(mktemp -d)" || die "مش قادر أعمل مجلد مؤقت"
trap 'rm -rf "$WORK"' EXIT
SUB_USE="$WORK/subs.srt"
cp "$SRT" "$SUB_USE" || die "مش قادر أنسخ ملف الترجمة لمجلد مؤقت"

if [ "${GLOSSARY:-1}" != "0" ]; then
  if apply_glossary "$SUB_USE"; then
    say "تصحيح الأسماء: ${GLOSS_REPLACED} تصحيح من ${GLOSS_RULES_HIT} قاعدة ($GLOSS_FILE_USED)"
  else
    warn "مش قادر أطبّق التصحيحات — هحرق الترجمة زي ما هي."
  fi
else
  say "تصحيح الأسماء متوقف (GLOSSARY=0)."
fi

require_mem 400 "حرق الترجمة وإعادة ترميز 1080x1920"
require_disk 500 "$(dirname "$IN")" "فيديو الخروج"

FONT_SIZE="${FONT_SIZE:-14}"
MARGIN_V="${MARGIN_V:-40}"
CRF="${CRF:-20}"
if [ -n "${PRESET:-}" ]; then
  :
elif [ "$IS_TERMUX" = 1 ]; then
  PRESET="veryfast"   # على الموبايل medium بطيء جدًا
else
  PRESET="medium"
fi

if [ -z "$OUT" ]; then
  OUT="${IN%.*}_reels.mp4"
fi

# تهريب المسار لو فيه مسافات أو نقطتين — الملف المؤقت عادةً نضيف، والتهريب للاحتياط
ESC=$(printf '%s' "$SUB_USE" | sed -e 's/\\/\\\\/g' -e 's/:/\\:/g' -e "s/'/\\\\'/g")

say "== حرق الترجمة على 1080x1920 (preset=$PRESET, crf=$CRF) =="
if ! ffmpeg -y -loglevel error -i "$IN" \
  -vf "scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,subtitles=filename='${ESC}':force_style='FontName=${FONT},FontSize=${FONT_SIZE},PrimaryColour=&H00FFFFFF,OutlineColour=&H00000000,BorderStyle=1,Outline=3,Shadow=0,Alignment=2,MarginV=${MARGIN_V}'" \
  -c:v libx264 -crf "$CRF" -preset "$PRESET" -c:a aac -b:a 192k -movflags +faststart "$OUT"; then
  die "FFmpeg فشل في الحرق. غالبًا مساحة القرص أو الرام. جرّب تقفل تطبيقات أو فيديو أقصر."
fi

say "== التحقق من الخرج =="
[ -s "$OUT" ] || die "ملف الخرج مش موجود أو فاضي — الحرق منجحش."

SIZE=$(ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$OUT" 2>/dev/null)
if [ "$SIZE" != "1080,1920" ]; then
  die "مقاس الخرج مش 1080x1920 زي المطلوب (طلع: ${SIZE:-غير معروف}). متعتمدش على الملف ده: $OUT"
fi

OUT_DUR="$(media_duration "$OUT")" || die "مش قادر أقرأ مدة الخرج — الملف ممكن يكون تالف: $OUT"
OUT_DUR_INT="${OUT_DUR%.*}"
if [ "$OUT_DUR_INT" -lt $(( DUR_INT - 1 )) ]; then
  die "الخرج أقصر من المدخل (${OUT_DUR_INT} مقابل ${DUR_INT} ثانية) — الفيديو ناقص. متعتمدش عليه: $OUT"
fi

say ""
say "خلص: $OUT"
say "المقاس: 1080x1920 — المدة: ${OUT_DUR_INT} ثانية — الخط: $FONT — التصحيحات: ${GLOSS_REPLACED:-0}"
say "بص على الفيديو الأول قبل النشر: الترجمة في التلت الأسفل، ومتأكد إن السطور مقروءة على الموبايل."
