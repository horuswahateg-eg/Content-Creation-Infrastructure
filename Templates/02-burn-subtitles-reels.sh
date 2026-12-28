#!/usr/bin/env bash
# قالب 02 — حرق الترجمة على فيديو بمقاس ريلز عمودي 1080x1920
# الأداة: FFmpeg (لازم يكون مبني بـ libass)
# ملاحظة: MarginV محسوب بوحدات الترجمة (الارتفاع الافتراضي 288)، فـ 40 = حوالي 270 بكسل من تحت على فيديو 1920
# الاستخدام: ./02-burn-subtitles-reels.sh <فيديو> <ملف.srt> [ملف الخروج]
set -euo pipefail

IN="${1:?الاستخدام: ./02-burn-subtitles-reels.sh <فيديو> <ملف.srt> [خروج]}"
SRT="${2:?لازم تحدد ملف الترجمة .srt}"
OUT="${3:-${IN%.*}_reels.mp4}"

[ -f "$IN" ] || { echo "مش لاقي الفيديو: $IN"; exit 1; }
[ -f "$SRT" ] || { echo "مش لاقي الترجمة: $SRT"; exit 1; }
command -v ffmpeg >/dev/null 2>&1 || { echo "FFmpeg مش متثبت"; exit 1; }
ffmpeg -hide_banner -buildconf 2>/dev/null | grep -q libass || { echo "الـ FFmpeg عندك مش مبني بـ libass، مش هيقدر يحرق الترجمة"; exit 1; }

echo "== حرق الترجمة على 1080x1920 =="
ffmpeg -y -loglevel error -i "$IN" \
  -vf "scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2:color=black,setsar=1,subtitles=${SRT}:force_style='FontName=DejaVu Sans,FontSize=14,PrimaryColour=&H00FFFFFF,OutlineColour=&H00000000,BorderStyle=1,Outline=3,Shadow=0,Alignment=2,MarginV=40'" \
  -c:v libx264 -crf 20 -preset medium -c:a aac -b:a 192k -movflags +faststart "$OUT"

echo "خلص: $OUT"
ffprobe -v error -select_streams v:0 -show_entries stream=width,height -of csv=p=0 "$OUT"
