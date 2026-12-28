#!/usr/bin/env bash
# lib-env.sh — فحص البيئة المشترك للقوالب الأربعة.
# مش بيتشغل لوحده: كل قالب بيعمله source من جوه نفسه:
#   . "$(dirname "$0")/lib-env.sh"
#
# الفكرة: كل قالب بيسأل الملف ده قبل ما يبدأ. لو حاجة ناقصة أو الرام مش كفاية
# بيوقف ويقول السبب وأمر التثبيت — بدل ما يكمل ويطلع نتيجة ناقصة من غير ما حد ياخد باله.

IS_TERMUX=0
case "${PREFIX:-}" in
  *com.termux*) IS_TERMUX=1 ;;
esac
if [ -d /data/data/com.termux/files/usr ]; then IS_TERMUX=1; fi

if [ "$IS_TERMUX" = 1 ]; then PLATFORM="Termux (أندرويد)"; else PLATFORM="كمبيوتر"; fi

say()  { printf '%s\n' "$*"; }
warn() { printf 'تنبيه: %s\n' "$*" >&2; }
die()  { printf 'توقف: %s\n' "$*" >&2; exit 1; }

# ------------------------------------------------------------------
# الرام والمساحة
# ------------------------------------------------------------------

# ميجابايت متاحة دلوقتي، من /proc/meminfo (شغال على لينكس وأندرويد)
mem_available_mb() {
  local key val unit
  while read -r key val unit; do
    if [ "$key" = "MemAvailable:" ]; then
      printf '%s' $(( val / 1024 ))
      return 0
    fi
  done < /proc/meminfo
  return 1
}

require_mem() {  # require_mem <ميجا مطلوبة> <السبب>
  local need="$1" why="$2" have
  if ! have=$(mem_available_mb); then
    warn "مش قادر أقرأ /proc/meminfo، فمش هقدر أتأكد إن الرام كفاية. هكمل وأنا مش متأكد."
    return 0
  fi
  if [ "$have" -lt "$need" ]; then
    die "الرام المتاحة ${have} ميجا والمطلوب ${need} ميجا على الأقل لـ${why}. اقفل التطبيقات التانية وجرب تاني."
  fi
  say "الرام: ${have} ميجا متاحة (المطلوب ${need}+) — تمام"
}

# ميجابايت فاضية على القسم اللي فيه المسار
disk_free_mb() {
  local dir="$1" line fs blocks used avail cap mnt
  line=$(df -Pk "$dir" 2>/dev/null | tail -n 1) || return 1
  [ -n "$line" ] || return 1
  read -r fs blocks used avail cap mnt <<< "$line"
  case "$avail" in ''|*[!0-9]*) return 1 ;; esac
  printf '%s' $(( avail / 1024 ))
}

require_disk() {  # require_disk <ميجا> <مسار> <السبب>
  local need="$1" dir="$2" why="$3" have
  if ! have=$(disk_free_mb "$dir"); then
    warn "مش قادر أقرأ المساحة الفاضية في $dir. هكمل وأنا مش متأكد."
    return 0
  fi
  if [ "$have" -lt "$need" ]; then
    die "المساحة الفاضية في $dir هي ${have} ميجا والمطلوب ${need} ميجا على الأقل لـ${why}."
  fi
  say "المساحة: ${have} ميجا فاضية (المطلوب ${need}+) — تمام"
}

# ------------------------------------------------------------------
# الأدوات
# ------------------------------------------------------------------

need_cmd() {  # need_cmd <الأمر> <أمر التثبيت على الموبايل> <أمر التثبيت على الكمبيوتر>
  local c="$1" mobile="$2" desktop="$3"
  if command -v "$c" >/dev/null 2>&1; then
    return 0
  fi
  if [ "$IS_TERMUX" = 1 ]; then
    die "مش لاقي الأمر $c. ثبّته بـ: $mobile"
  else
    die "مش لاقي الأمر $c. ثبّته بـ: $desktop"
  fi
}

need_ffmpeg() {
  need_cmd ffmpeg "pkg install ffmpeg" "sudo apt install ffmpeg"
  need_cmd ffprobe "pkg install ffmpeg" "sudo apt install ffmpeg"
}

need_filter() {  # need_filter <اسم الفلتر> <الاستخدام>
  local f="$1" why="$2" listing
  listing=$(ffmpeg -hide_banner -filters 2>/dev/null) || true
  if ! grep -qE "[[:space:]]${f}[[:space:]]" <<< "$listing"; then
    die "نسخة FFmpeg اللي عندك مفيهاش الفلتر $f المطلوب لـ${why}. على الموبايل: pkg install ffmpeg، وعلى الكمبيوتر نزّل نسخة كاملة من ffmpeg.org."
  fi
}

# مدة الملف بالثواني (كسر عشري)، أو فاضي لو مش قادر
media_duration() {
  local d
  d=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$1" 2>/dev/null) || return 1
  case "$d" in ''|*[!0-9.]*) return 1 ;; esac
  printf '%s' "$d"
}

# ------------------------------------------------------------------
# محرك التفريغ: whisper.cpp أولًا، وبعده faster-whisper
# ------------------------------------------------------------------

whisper_cpp_bin() {
  local c
  for c in "${WHISPER_CPP_BIN:-}" \
           "$(command -v whisper-cli 2>/dev/null)" \
           "$(command -v whisper-cpp 2>/dev/null)" \
           "$HOME/whisper.cpp/build/bin/whisper-cli" \
           "$HOME/whisper.cpp/build/bin/main" \
           "$HOME/whisper.cpp/main" \
           "${PREFIX:-/usr}/bin/whisper-cli"; do
    if [ -n "$c" ] && [ -x "$c" ]; then
      printf '%s' "$c"
      return 0
    fi
  done
  return 1
}

whisper_cpp_model() {  # whisper_cpp_model <tiny|base|small|medium|large-v3>
  local m="$1" p
  for p in "${WHISPER_MODEL_DIR:+$WHISPER_MODEL_DIR/ggml-$m.bin}" \
           "$HOME/whisper.cpp/models/ggml-$m.bin" \
           "$HOME/whisper.cpp/ggml-$m.bin" \
           "$HOME/.cache/whisper.cpp/ggml-$m.bin" \
           "${PREFIX:-/usr}/share/whisper.cpp/ggml-$m.bin" \
           "./models/ggml-$m.bin"; do
    if [ -n "$p" ] && [ -f "$p" ]; then
      printf '%s' "$p"
      return 0
    fi
  done
  return 1
}

fw_available() {
  python3 -c 'import faster_whisper' >/dev/null 2>&1
}

# ------------------------------------------------------------------
# تصحيح الأسماء التجارية من ملف glossary
# ------------------------------------------------------------------

trim_spaces() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

# apply_glossary <ملف النص> [ملف التصحيحات]
# بعد ما تخلص: GLOSS_RULES_HIT (عدد القواعد اللي اشتغلت)
#              GLOSS_REPLACED (عدد المرات اللي اتغيرت)
# الملف بيتعدل في مكانه. لو ملف التصحيحات مش موجود: مفيش تغيير، ومش خطأ.
apply_glossary() {
  local f="$1"
  local gl="${2:-${GLOSSARY_FILE:-$(dirname "${BASH_SOURCE[0]}")/glossary-ar.txt}}"
  GLOSS_RULES_HIT=0
  GLOSS_REPLACED=0
  GLOSS_FILE_USED="$gl"

  [ -f "$f" ] || return 1
  if [ ! -f "$gl" ]; then
    return 0
  fi

  local text line wrong right rest hits
  text=$(cat "$f") || return 1

  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    case "$line" in ''|'#'*) continue ;; esac
    case "$line" in *">"*) ;; *) continue ;; esac
    wrong=$(trim_spaces "${line%%=>*}")
    right=$(trim_spaces "${line#*=>}")
    [ -n "$wrong" ] || continue
    if [[ "$text" == *"$wrong"* ]]; then
      rest="$text"
      hits=0
      while [[ "$rest" == *"$wrong"* ]]; do
        rest="${rest#*"$wrong"}"
        hits=$(( hits + 1 ))
      done
      text="${text//"$wrong"/"$right"}"
      GLOSS_RULES_HIT=$(( GLOSS_RULES_HIT + 1 ))
      GLOSS_REPLACED=$(( GLOSS_REPLACED + hits ))
    fi
  done < "$gl"

  printf '%s\n' "$text" > "$f" || return 1
  return 0
}

# فيه حروف عربية في الملف؟
has_arabic() {
  LC_ALL=C grep -qE $'[\xd8-\xda]' "$1" 2>/dev/null
}

# ------------------------------------------------------------------
# الخطوط (لقالب 02)
# ------------------------------------------------------------------

# أول خط موجود من القائمة، أو فاضي لو مفيش ولا واحد
pick_font() {
  local want families
  command -v fc-list >/dev/null 2>&1 || return 1
  families=$(fc-list --format '%{family}\n' 2>/dev/null | tr ',' '\n')
  for want in "$@"; do
    if grep -Fqix "$want" <<< "$families"; then
      printf '%s' "$want"
      return 0
    fi
  done
  return 1
}

has_arabic_font() {
  command -v fc-list >/dev/null 2>&1 || return 1
  [ -n "$(fc-list :lang=ar family 2>/dev/null)" ]
}
