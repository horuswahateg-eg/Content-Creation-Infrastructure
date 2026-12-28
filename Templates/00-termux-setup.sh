#!/usr/bin/env bash
# 00-termux-setup.sh — تجهيز مرة واحدة على Termux (أندرويد)
#
# بيثبّت: ffmpeg (من pkg)، خط عربي، ويشوف whisper.cpp والموديل — وينزّلهم لو مش موجودين.
# كل خطوة بتتحقق من نفسها. لو حاجة ناقصة بيقولك إيه هي وأمرها، مش بيكمل ويسيبك تكتشف بعدين.
#
# الاستخدام:
#   bash Templates/00-termux-setup.sh                 # تجهيز بموديل small (مستحسن للموبايل)
#   bash Templates/00-termux-setup.sh --model base    # موديل أخف وأسرع
#   bash Templates/00-termux-setup.sh --check         # فحص بس، مفيش تثبيت ومفيش تنزيل
#
# أحجام التنزيل: tiny ≈ 75 ميجا، base ≈ 142 ميجا، small ≈ 466 ميجا
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib-env.sh"

MODEL="small"
CHECK_ONLY=0
WHISPER_DIR="${WHISPER_DIR:-$HOME/whisper.cpp}"
FONT_DIR="${PREFIX:-/usr}/share/fonts/TTF"
FONT_URL="https://raw.githubusercontent.com/google/fonts/main/ofl/amiri/Amiri-Regular.ttf"

while [ $# -gt 0 ]; do
  case "$1" in
    --model)   MODEL="${2:-}"; shift 2 || die "--model محتاج اسم موديل (tiny|base|small)" ;;
    --check)   CHECK_ONLY=1; shift ;;
    -h|--help) sed -n '2,15p' "$0"; exit 0 ;;
    *)         die "خيار مش معروف: $1" ;;
  esac
done

case "$MODEL" in
  tiny|base|small) ;;
  medium|large|large-v1|large-v2|large-v3)
    die "موديل $MODEL مش للموبايل: محتاج رام أكتر من المتاح على تليفون. استخدم small أو base." ;;
  *) die "اسم موديل مش معروف: $MODEL — المتاح للموبايل: tiny, base, small" ;;
esac

if [ "$IS_TERMUX" != 1 ]; then
  say "السكربت ده للتجهيز على Termux (أندرويد) بس."
  say "لو إنت على كمبيوتر، شوف قسم «الكمبيوتر» في README: التثبيت هناك apt/pip ومش محتاج السكربت ده."
  exit 1
fi

say "== تجهيز Termux — موديل $MODEL =="
[ "$CHECK_ONLY" = 1 ] && say "(وضع الفحص بس: مفيش تثبيت ولا تنزيل)"

PROBLEMS=0
note_problem() { PROBLEMS=$(( PROBLEMS + 1 )); printf 'ناقص: %s\n' "$*" >&2; }

# ------------------------------------------------------------------
say ""
say "== 1/5 تحديث قوائم الحزم =="
if [ "$CHECK_ONLY" = 1 ]; then
  say "اتخطّى (فحص بس)"
else
  if pkg update -y >/dev/null 2>&1; then
    say "تم"
  else
    note_problem "pkg update فشل — يمكن مفيش إنترنت. جرّب: pkg update -y"
  fi
fi

# ------------------------------------------------------------------
say ""
say "== 2/5 أدوات النظام: ffmpeg، fontconfig، git، cmake، make، clang =="
if [ "$CHECK_ONLY" = 1 ]; then
  for c in ffmpeg ffprobe fc-cache fc-list git cmake make clang curl; do
    if command -v "$c" >/dev/null 2>&1; then say "  موجود: $c"; else note_problem "$c مش متثبت (pkg install $c)"; fi
  done
else
  if pkg install -y ffmpeg fontconfig git cmake make clang curl >/dev/null 2>&1; then
    say "تم تثبيت الحزم"
  else
    note_problem "pkg install فشل — جرّب يدويًا: pkg install -y ffmpeg fontconfig git cmake make clang curl"
  fi
  for c in ffmpeg ffprobe fc-cache fc-list git cmake make clang curl; do
    if command -v "$c" >/dev/null 2>&1; then say "  موجود: $c"; else note_problem "$c لسه مش موجود"; fi
  done
fi

if command -v ffmpeg >/dev/null 2>&1; then
  BUILDCONF=$(ffmpeg -hide_banner -buildconf 2>/dev/null) || true
  if grep -q libass <<< "$BUILDCONF"; then
    say "  ffmpeg فيه libass (لازم لحرق الترجمة) — تمام"
  else
    note_problem "ffmpeg مش مبني بـ libass — حرق الترجمة (قالب 02) مش هيشتغل. جرّب: pkg reinstall ffmpeg"
  fi
  FILTERS=$(ffmpeg -hide_banner -filters 2>/dev/null) || true
  for f in loudnorm colorkey subtitles; do
    if grep -qE "[[:space:]]${f}[[:space:]]" <<< "$FILTERS"; then
      say "  فلتر $f موجود"
    else
      note_problem "فلتر $f مش موجود في FFmpeg"
    fi
  done
fi

# ------------------------------------------------------------------
say ""
say "== 3/5 خط عربي =="
FAMILIES=$(fc-list --format '%{family}\n' 2>/dev/null | tr ',' '\n')
if command -v fc-list >/dev/null 2>&1 && grep -Fqix "Amiri" <<< "$FAMILIES"; then
  say "خط Amiri متثبت بالفعل — تمام"
elif [ "$CHECK_ONLY" = 1 ]; then
  if has_arabic_font; then
    say "Amiri مش متثبت، بس فيه خط عربي تاني على النظام — الترجمة العربية هتظهر"
  else
    note_problem "مفيش أي خط عربي — الترجمة العربية هتطلع مربعات"
  fi
else
  mkdir -p "$FONT_DIR" || note_problem "مش قادر أعمل مجلد الخطوط: $FONT_DIR"
  if curl -L --fail --silent --show-error -o "$FONT_DIR/Amiri-Regular.ttf" "$FONT_URL"; then
    if [ -s "$FONT_DIR/Amiri-Regular.ttf" ]; then
      fc-cache -f >/dev/null 2>&1
      FAMILIES=$(fc-list --format '%{family}\n' 2>/dev/null | tr ',' '\n')
      if grep -Fqix "Amiri" <<< "$FAMILIES"; then
        say "خط Amiri اتنزّل واتفعّل — تمام"
      else
        note_problem "الخط اتنزّل بس fc-cache مش شايفه. جرّب: fc-cache -f -v"
      fi
    else
      note_problem "ملف الخط نزل فاضي"
    fi
  else
    note_problem "تنزيل الخط فشل — جرّب تاني لما يكون فيه إنترنت"
  fi
fi

# ------------------------------------------------------------------
say ""
say "== 4/5 whisper.cpp =="
BIN=""
if BIN="$(whisper_cpp_bin)"; then
  say "موجود: $BIN"
else
  if [ "$CHECK_ONLY" = 1 ]; then
    note_problem "whisper.cpp مش مبني (bash Templates/00-termux-setup.sh يبنيه)"
  else
    command -v cmake >/dev/null 2>&1 && command -v clang >/dev/null 2>&1 && command -v git >/dev/null 2>&1 \
      || die "محتاج cmake وclang وgit قبل بناء whisper.cpp — ثبّتهم: pkg install cmake clang git"
    if [ -d "$WHISPER_DIR/.git" ]; then
      say "المستودع موجود في $WHISPER_DIR — هبني عليه"
    else
      say "بنزّل whisper.cpp في $WHISPER_DIR"
      git clone --depth 1 https://github.com/ggml-org/whisper.cpp "$WHISPER_DIR" || note_problem "تنزيل whisper.cpp فشل"
    fi
    if [ -d "$WHISPER_DIR" ]; then
      say "ببني whisper-cli (بياخد شوية دقايق على الموبايل)…"
      if ( cd "$WHISPER_DIR" \
           && cmake -B build -DCMAKE_BUILD_TYPE=Release -DGGML_OPENMP=OFF -DWHISPER_BUILD_TESTS=OFF >/dev/null 2>&1 \
           && cmake --build build -j"$(nproc 2>/dev/null || echo 2)" --target whisper-cli ); then
        say "البناء تم"
      else
        note_problem "بناء whisper.cpp فشل — شوف رسالة الخطأ فوق"
      fi
    fi
    if BIN="$(whisper_cpp_bin)"; then
      say "تم: $BIN"
    else
      note_problem "whisper-cli لسه مش موجود بعد البناء"
    fi
  fi
fi

# ------------------------------------------------------------------
say ""
say "== 5/5 موديل ggml-$MODEL.bin =="
MODEL_PATH=""
if MODEL_PATH="$(whisper_cpp_model "$MODEL")"; then
  say "موجود: $MODEL_PATH"
else
  if [ "$CHECK_ONLY" = 1 ]; then
    note_problem "موديل ggml-$MODEL.bin مش موجود"
  else
    [ -n "$BIN" ] || say "تنبيه: هعمل تنزيل الموديل، بس whisper.cpp نفسه مش جاهز — التفريغ مش هيشتغل قبل ما يتحل."
    case "$MODEL" in
      tiny)  MIN_MB=50 ;;
      base)  MIN_MB=100 ;;
      small) MIN_MB=350 ;;
      *)     MIN_MB=350 ;;
    esac
    mkdir -p "$WHISPER_DIR/models" || die "مش قادر أعمل مجلد الموديلات"
    TARGET="$WHISPER_DIR/models/ggml-$MODEL.bin"
    say "بنزّل $MODEL (ده أكبر تنزيل، مرة واحدة بس)…"
    if curl -L --fail --show-error --progress-bar -o "$TARGET.part" \
         "https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-$MODEL.bin"; then
      SIZE_MB=$(( $(wc -c < "$TARGET.part") / 1048576 ))
      if [ "$SIZE_MB" -ge "$MIN_MB" ]; then
        mv "$TARGET.part" "$TARGET"
        say "اتنزّل: $TARGET (${SIZE_MB} ميجا)"
        MODEL_PATH="$TARGET"
      else
        rm -f "$TARGET.part"
        note_problem "التنزيل ناقص (${SIZE_MB} ميجا بس) — اتمسح. جرّب تاني"
      fi
    else
      rm -f "$TARGET.part"
      note_problem "تنزيل الموديل فشل — جرّب تاني لما يكون فيه إنترنت"
    fi
  fi
fi

# ------------------------------------------------------------------
say ""
say "== التحقق النهائي: هل whisper.cpp بيفتح الموديل فعلًا؟ =="
if [ -n "${BIN:-}" ] && [ -n "${MODEL_PATH:-}" ] && command -v ffmpeg >/dev/null 2>&1; then
  TMPD=$(mktemp -d) || die "مش قادر أعمل مجلد مؤقت"
  ffmpeg -y -loglevel error -f lavfi -i anullsrc=r=16000:cl=mono -t 1 -c:a pcm_s16le "$TMPD/silence.wav" 2>/dev/null
  if [ -s "$TMPD/silence.wav" ] && timeout 180 "$BIN" -m "$MODEL_PATH" -f "$TMPD/silence.wav" -l ar -np >/dev/null 2>&1; then
    say "تمام: whisper.cpp فتح الموديل واشتغل"
  else
    note_problem "whisper.cpp مش قادر يشتغل بالموديل ده — شوف: $BIN -m $MODEL_PATH -f <ملف wav>"
  fi
  rm -rf "$TMPD"
else
  say "اتخطّى (محتاج whisper.cpp وموديل وffmpeg قبل الفحص ده)"
fi

# ------------------------------------------------------------------
say ""
if [ "$PROBLEMS" -eq 0 ]; then
  say "كل حاجة جاهزة."
  say "جرّب دلوقتي:"
  say "  bash Templates/03-clean-voiceover.sh صوتك.m4a"
  say "  bash Templates/01-transcribe.sh صوتك_clean_16k.wav small ar"
else
  say "في $PROBLEMS حاجة ناقصة — شوف السطور اللي فوق. القوالب هتقف وتقولك نفس السبب لو شغلتها دلوقتي."
  exit 1
fi
