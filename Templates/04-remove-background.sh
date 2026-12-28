#!/usr/bin/env bash
# قالب 04 — إزالة خلفية صورة أو مجلد صور
#
# الطريق الأول: rembg (ذكاء اصطناعي، مفتوح المصدر MIT) — على الكمبيوتر.
# على الموبايل: rembg محتاج onnxruntime وده مش متاح لبايثون على Termux، فالقالب
#               بيوقف ويقول كده بدل ما يكمل بنتيجة غلط. لو خلفية الصورة لون واحد
#               (أبيض/أخضر) استخدم: FLAT_BG=1 bash 04-remove-background.sh img.png
#
# التثبيت (كمبيوتر): pip install "rembg[cli]"
# تحذير: أول تشغيل بينزّل موديل 176 ميجا، والبرنامج محتاج معالج كويس (CPU قوي أو GPU).
# الاستخدام: bash 04-remove-background.sh <صورة أو مجلد>
set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/lib-env.sh"

IN="${1:-}"
[ -n "$IN" ] || die "الاستخدام: bash 04-remove-background.sh <صورة أو مجلد>"
[ -e "$IN" ] || die "مش لاقي: $IN"

FLAT_BG="${FLAT_BG:-0}"
KEY_COLOR="${KEY_COLOR:-0xFFFFFF}"
KEY_SIMILARITY="${KEY_SIMILARITY:-0.12}"
KEY_BLEND="${KEY_BLEND:-0.05}"

say "== فحص البيئة ($PLATFORM) =="

HAS_REMBG=0
if python3 -c 'import rembg' >/dev/null 2>&1; then
  HAS_REMBG=1
fi

if [ "$HAS_REMBG" = 0 ] && [ "$FLAT_BG" != "1" ]; then
  if [ "$IS_TERMUX" = 1 ]; then
    die "إزالة الخلفية بالذكاء الاصطناعي محتاجة rembg + onnxruntime، وonnxruntime مش متاح لبايثون على Termux. يعني القالب ده مش هيشتغل على الموبايل — شغّله على الكمبيوتر أو على GitHub Actions.
لو خلفية الصورة لون واحد (أبيض مثلًا) فيه بديل جوه القالب: FLAT_BG=1 bash 04-remove-background.sh <الصورة>"
  else
    die "rembg مش متثبت: pip install \"rembg[cli]\"  (وبيحتاج معالج كويس)"
  fi
fi

if [ "$HAS_REMBG" = 0 ]; then
  need_ffmpeg
  need_filter colorkey "إزالة خلفية لون واحد"
  say "الطريق: FFmpeg colorkey (خلفية لون واحد) — اللون: $KEY_COLOR"
  if [ -d "$IN" ]; then
    OUT="${IN%/}_nobg"
    mkdir -p "$OUT" || die "مش قادر أعمل مجلد الخرج: $OUT"
    N=0; FAILED=0
    for p in "$IN"/*; do
      [ -f "$p" ] || continue
      case "${p##*.}" in png|PNG|jpg|JPG|jpeg|JPEG|webp|WEBP) ;; *) continue ;; esac
      name="$(basename "${p%.*}").png"
      if ffmpeg -y -loglevel error -i "$p" -vf "colorkey=${KEY_COLOR}:${KEY_SIMILARITY}:${KEY_BLEND},format=rgba" -frames:v 1 "$OUT/$name"; then
        N=$(( N + 1 ))
      else
        FAILED=$(( FAILED + 1 ))
        warn "فشلت الصورة: $p"
      fi
    done
    [ "$N" -gt 0 ] || die "مفيش صورة واحدة اتعملت في $IN — راجع الصيغ أو جرّب صورة واحدة الأول."
    [ "$FAILED" -eq 0 ] || warn "في $FAILED صورة فشلت — شوف الرسايل فوق."
    say "خلص: $N صورة في $OUT"
  else
    OUT="${IN%.*}_nobg.png"
    ffmpeg -y -loglevel error -i "$IN" -vf "colorkey=${KEY_COLOR}:${KEY_SIMILARITY}:${KEY_BLEND},format=rgba" -frames:v 1 "$OUT" \
      || die "FFmpeg فشل في إزالة اللون."
    [ -s "$OUT" ] || die "ملف الخرج مش موجود أو فاضي."
    say "خلص: $OUT"
    warn "دي إزالة لون واحد، مش ذكاء اصطناعي: بتنفع مع خلفية سادة، ومش بتنفع مع خلفية فيها تفاصيل أو ظل."
  fi
  exit 0
fi

# --- طريق rembg ---
require_mem 1200 "إزالة الخلفية بـ rembg"
require_disk 800 "$(dirname "$IN")" "موديل rembg وملفات الخرج"

if [ -d "$IN" ]; then
  OUT="${IN%/}_nobg"
  mkdir -p "$OUT" || die "مش قادر أعمل مجلد الخرج: $OUT"
  say "== إزالة الخلفية من كل صور المجلد =="
  python3 - "$IN" "$OUT" <<'PY' || die "rembg فشل. غالبًا الموديل مش قادر ينزل أو الرام مش كفاية."
import sys, pathlib
from rembg import remove
from PIL import Image

src, dst = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
exts = {".png", ".jpg", ".jpeg", ".webp"}
n, failed = 0, []
for p in sorted(src.iterdir()):
    if p.suffix.lower() in exts:
        try:
            remove(Image.open(p)).save(dst / (p.stem + ".png"))
            n += 1
        except Exception as e:
            failed.append(f"{p.name}: {e}")
print(f"اتعملت {n} صورة في {dst}")
for f in failed:
    print("فشلت:", f)
if n == 0:
    sys.exit(1)
PY
  say "خلص: $OUT"
else
  OUT="${IN%.*}_nobg.png"
  say "== إزالة الخلفية =="
  python3 - "$IN" "$OUT" <<'PY' || die "rembg فشل. غالبًا الموديل مش قادر ينزل أو الرام مش كفاية."
import sys
from rembg import remove
from PIL import Image
img = remove(Image.open(sys.argv[1]))
img.save(sys.argv[2])
print("المقاس:", img.size, "الشفافية:", img.mode)
PY
  [ -s "$OUT" ] || die "ملف الخرج مش موجود أو فاضي."
  say "خلص: $OUT"
fi
