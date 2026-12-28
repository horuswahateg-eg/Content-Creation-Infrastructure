#!/usr/bin/env bash
# قالب 03 — تجهيز صوت للتعليق: تنظيف وتطبيع المستوى
#
# الأداة: FFmpeg بس (مفيش أي تثبيت زيادة)
# الاستخدام: bash 03-clean-voiceover.sh <ملف الصوت أو الفيديو> [ملف الخروج]
# مثال:      bash 03-clean-voiceover.sh raw.m4a
#
# الخرج: WAV 48 كيلوهرتز مونو منضف + نسخة 16 كيلوهرتز جاهزة لقالب التفريغ.
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib-env.sh"

IN="${1:-}"
OUT="${2:-}"
[ -n "$IN" ] || die "الاستخدام: bash 03-clean-voiceover.sh <ملف الصوت> [ملف الخروج]"

say "== فحص البيئة ($PLATFORM) =="
need_ffmpeg
need_filter loudnorm "تطبيع مستوى الصوت"
need_filter highpass "قص الترددات المنخفضة"
need_filter lowpass "قص الترددات العالية"

[ -f "$IN" ] || die "مش لاقي الملف: $IN"
[ -r "$IN" ] || die "الملف موجود بس مش مقروء: $IN"

DUR="$(media_duration "$IN")" || die "مش قادر أقرأ مدة الملف — يمكن يكون تالف أو مش صوت/فيديو: $IN"
DUR_INT="${DUR%.*}"
case "$DUR_INT" in 0) die "مدة الملف صفر — مفيش صوت أنضفه: $IN" ;; esac

require_mem 200 "تنظيف الصوت"
require_disk 200 "$(dirname "$IN")" "ملفات الصوت الناتجة"

BASE="${IN%.*}"
[ "$BASE" = "$IN" ] && BASE="${IN}_out"
[ -n "$OUT" ] || OUT="${BASE}_clean.wav"

say "== 1/3 قص الترددات المنخفضة والعالية + تطبيع على -16 LUFS =="
if ! ffmpeg -y -loglevel error -i "$IN" \
  -af "highpass=f=90,lowpass=f=12000,loudnorm=I=-16:TP=-1.5:LRA=11" \
  -ar 48000 -ac 1 "$OUT"; then
  die "FFmpeg فشل في تنظيف الصوت. غالبًا الملف مش سليم أو المساحة مش كفاية."
fi
[ -s "$OUT" ] || die "ملف الصوت المنضف طلع فاضي — مفيش صوت في المدخل."

say "== 2/3 نسخة 16 كيلوهرتز مونو للتفريغ (قالب 01) =="
if ! ffmpeg -y -loglevel error -i "$OUT" -ac 1 -ar 16000 -c:a pcm_s16le "${BASE}_16k.wav"; then
  die "فشل عمل نسخة 16 كيلوهرتز."
fi

say "== 3/3 التحقق من الخرج =="
INFO=$(ffprobe -v error -select_streams a:0 -show_entries stream=sample_rate,channels -of csv=p=0 "$OUT" 2>/dev/null)
if [ "$INFO" != "48000,1" ]; then
  die "الخرج مش 48 كيلوهرتز مونو زي المطلوب (طلع: ${INFO:-غير معروف}). متعتمدش على الملف: $OUT"
fi
OUT_DUR="$(media_duration "$OUT")" || die "مش قادر أقرأ مدة الخرج — الملف ممكن يكون تالف."
OUT_DUR_INT="${OUT_DUR%.*}"
if [ "$OUT_DUR_INT" -lt $(( DUR_INT - 1 )) ]; then
  die "الصوت المنضف أقصر من الأصلي (${OUT_DUR_INT} مقابل ${DUR_INT} ثانية) — الملف ناقص. متعتمدش عليه: $OUT"
fi

say ""
say "خلص:"
say "  $OUT           (48 كيلوهرتز مونو، -16 LUFS)"
say "  ${BASE}_16k.wav  (جاهز لقالب 01)"
say "المدة: ${OUT_DUR_INT} ثانية"
say "اسمَع الملف قبل ما تبني عليه: التطبيع بيرفع الصوت، ولو التسجيل فيه ضوضاء قوية هتسمعها أعلى."
