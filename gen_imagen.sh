#!/bin/bash
set -e
cd /tmp/genie/layman-layer-deck-1778187699
KEY="${GENIE_SERVICE_GEMINI_API_KEY:-$GEMINI_API_KEY}"
HERO_MODEL="gemini-3-pro-image-preview"
FAST_MODEL="gemini-2.5-flash-image"

gen_one() {
  local role="$1" prompt="$2" model="$3"
  local out="assets/${role}.jpg"
  curl -sS -X POST \
    "https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${KEY}" \
    -H "Content-Type: application/json" \
    -d "$(jq -nc --arg p "$prompt" '{contents:[{parts:[{text:$p}]}],generationConfig:{responseModalities:["IMAGE"]}}')" \
    > "assets/${role}.resp.json" 2>/dev/null
  jq -r '.candidates[0].content.parts[]? | select(.inlineData) | .inlineData.data' "assets/${role}.resp.json" 2>/dev/null \
    | base64 -d > "$out" 2>/dev/null
  if [ -s "$out" ]; then
    magick "$out" -quality 78 -strip -resize '1600x>' "$out" 2>/dev/null || true
    echo "OK: $out ($(stat -f%z "$out" 2>/dev/null || stat -c%s "$out") bytes)"
  else
    rm -f "$out"
    echo "FAIL: $role"
    cat "assets/${role}.resp.json" | head -c 500
  fi
}
export -f gen_one
export KEY

mkdir -p assets

gen_one hero "wide editorial still life: a single warm-orange #ff5a1f geometric shape (a tilted rectangle, like a doorway) glowing softly on a bone-white #fafaf7 paper background, faint architectural grid lines, deep matte shadow, suggestion of a threshold being crossed, no text, no logos, no people, no devices" "$HERO_MODEL" &
PID_HERO=$!

gen_one section-1 "conceptual photograph: a vast crowd of small folded paper figures on a bone-white #fafaf7 surface, a single thin orange #ff5a1f line of light cutting across only a tiny fraction of them, overhead light, long soft shadows, sense of exclusion and scale, no faces, no text, no logos" "$FAST_MODEL" &
PID_S1=$!

gen_one section-2 "minimal product still: a smartphone laid flat on bone-white #fafaf7 paper, screen off, a single orange #ff5a1f sticky-note tab on its edge, soft window light, top-down, generous negative space, no UI shown, no logos, no brand marks" "$FAST_MODEL" &
PID_S2=$!

gen_one section-3 "abstract data visualization, hand-drawn ink on cream paper, two divergent curves — one flat grey line, one steep orange #ff5a1f line rising — minimal axis marks, no numbers, archival feel, no text labels" "$FAST_MODEL" &
PID_S3=$!

wait $PID_HERO $PID_S1 $PID_S2 $PID_S3
ls -la assets/
