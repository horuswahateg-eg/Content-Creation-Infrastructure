#!/usr/bin/env bash
# قالب 03 — تجهيز صوت للتعليق: تنظيف وتطبيع المستوى
# الأداة: FFmpeg بس (مفيش أي تثبيت زيادة)
# الاستخدام: ./03-clean-voiceover.sh <ملف الصوت أو الفيديو> [ملف الخروج]
set -euo pipefail

IN="${1:?الاستخدام: ./03-clean-voiceover.sh <ملف الصوت> [خروج]}"
BASE="${IN%.*}"
OUT="${2:-${BASE}_clean.wav}"

[ -f "$IN" ] || { echo "مش لاقي الملف: $IN"; exit 1; }
command -v ffmpeg >/dev/null 2>&1 || { echo "FFmpeg مش متثبت: sudo apt install ffmpeg"; exit 1; }

echo "== 1/2 قص الترددات المنخفضة والعالية + تطبيع على -16 LUFS =="
ffmpeg -y -loglevel error -i "$IN" \
  -af "highpass=f=90,lowpass=f=12000,loudnorm=I=-16:TP=-1.5:LRA=11" \
  -ar 48000 -ac 1 "$OUT"

echo "== 2/2 نسخة 16 كيلوهرتز مونو للتفريغ (قالب 01) =="
ffmpeg -y -loglevel error -i "$OUT" -ac 1 -ar 16000 -c:a pcm_s16le "${BASE}_16k.wav"

echo "خلص: $OUT + ${BASE}_16k.wav"
ffprobe -v error -show_entries stream=sample_rate,channels -of default=nw=1 "$OUT"
