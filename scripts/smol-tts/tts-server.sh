#!/usr/bin/env bash

FIFO="/tmp/piper_fifo"
MODEL="$HOME/.local/share/piper/en_US-hfc_male-medium.onnx"
LOCK_FILE="${XDG_RUNTIME_DIR:-/tmp}/smol-tts-server.lock"

exec 9> "$LOCK_FILE"
if ! flock -n 9; then
  echo "TTS server is already running" >&2
  exit 1
fi

rm -f "$FIFO"
mkfifo "$FIFO"

wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 0

# Keep FIFO permanently open so Piper never sees EOF
tail -f /dev/null > "$FIFO" &
KEEPER_PID=$!

piper-tts \
  --model "$MODEL" \
  --length_scale 1 \
  --output-raw < "$FIFO" | \
pw-cat \
  --playback \
  --raw \
  --format s16 \
  --rate 22050 \
  --channels 1 \
  --volume 2 \
  --target=tts_sink \
  -

kill $KEEPER_PID
