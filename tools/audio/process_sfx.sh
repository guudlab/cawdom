#!/usr/bin/env bash
# ElevenLabs'ten gelen MP3 efektlerini oyuna hazır WAV'a çevirir (bkz. docs/ses.md):
# baştaki sessizliği keser, 5 ms açılış / 30 ms kapanış sönümü ekler, tepe düzeyini
# -1 dBFS'e çeker, tek kanal 44,1 kHz 16 bit WAV yazar.
# Kullanım: tools/audio/process_sfx.sh <girdi.mp3> <çıktı.wav>
set -euo pipefail
in="$1"; out="$2"
tmp="$(mktemp --suffix=.wav)"
ffmpeg -v error -y -i "$in" -ac 1 -ar 44100 \
	-af "silenceremove=start_periods=1:start_threshold=-50dB,afade=t=in:d=0.005" "$tmp"
dur="$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$tmp")"
fade_start="$(python3 -c "print(max(0.0, $dur - 0.03))")"
peak="$(ffmpeg -v info -i "$tmp" -af volumedetect -f null - 2>&1 | sed -n 's/.*max_volume: \(-\?[0-9.]*\) dB.*/\1/p')"
gain="$(python3 -c "print(-1.0 - ($peak))")"
ffmpeg -v error -y -i "$tmp" -af "afade=t=out:st=$fade_start:d=0.03,volume=${gain}dB" \
	-c:a pcm_s16le -ar 44100 -ac 1 "$out"
rm -f "$tmp"
