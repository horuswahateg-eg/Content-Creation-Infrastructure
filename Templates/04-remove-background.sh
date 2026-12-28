#!/usr/bin/env bash
# قالب 04 — إزالة خلفية صورة أو مجلد صور
# الأداة: rembg (مفتوح المصدر، MIT)
# التثبيت:  pip install "rembg[cli]"
# تحذير: أول تشغيل بينزّل موديل 176 ميجا، والبرنامج محتاج معالج قوي (CPU كويس أو GPU)
# الاستخدام: ./04-remove-background.sh <صورة أو مجلد>
set -euo pipefail

IN="${1:?الاستخدام: ./04-remove-background.sh <صورة أو مجلد>}"
[ -e "$IN" ] || { echo "مش لاقي: $IN"; exit 1; }
python3 -c "import rembg" 2>/dev/null || { echo "rembg مش متثبت: pip install \"rembg[cli]\""; exit 1; }

if [ -d "$IN" ]; then
  OUT="${IN%/}_nobg"
  mkdir -p "$OUT"
  echo "== إزالة الخلفية من كل صور المجلد =="
  python3 - "$IN" "$OUT" <<'PY'
import sys, pathlib
from rembg import remove
from PIL import Image

src, dst = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
exts = {".png", ".jpg", ".jpeg", ".webp"}
n = 0
for p in sorted(src.iterdir()):
    if p.suffix.lower() in exts:
        remove(Image.open(p)).save(dst / (p.stem + ".png"))
        n += 1
print(f"اتعملت {n} صورة في {dst}")
PY
  echo "خلص: $OUT"
else
  OUT="${IN%.*}_nobg.png"
  echo "== إزالة الخلفية =="
  python3 - "$IN" "$OUT" <<'PY'
import sys
from rembg import remove
from PIL import Image
img = remove(Image.open(sys.argv[1]))
img.save(sys.argv[2])
print("المقاس:", img.size, "الشفافية:", img.mode)
PY
  echo "خلص: $OUT"
fi
