#!/bin/sh
# Reel SSIM: does the showreel repo carry the cut the site plays?
#
# Method is pinned so the number is comparable week to week. Change the method
# only by changing this file, never by hand.
#
#   fixed inputs   site  : https://krisnaaroraa-cpu.github.io/assets/media/reel.mp4
#                  repo  : https://raw.githubusercontent.com/krisnaaroraa-cpu/showreel/main/showreel-2026-v2.mp4
#   fixed filter   ffmpeg ssim, both inputs at native size, whole file, every frame
#                  (no frame skipping, no trimming: frame N of one is compared with frame N of the other)
#   fixed scale    native (1080x1920) and a second pass with both sides scaled to 540x960
#                  (lanczos default). Two numbers, both reported.
#   fixed timing   nothing time-based is sampled, so there is no sampling seed to drift.
#
# Usage: sh reel-ssim.sh [workdir]      (default /tmp/reel-ssim)
set -eu
DIR=${1:-/tmp/reel-ssim}
mkdir -p "$DIR"
cd "$DIR"
TS=$(date +%s)
SITE=https://krisnaaroraa-cpu.github.io/assets/media/reel.mp4
REPO=https://raw.githubusercontent.com/krisnaaroraa-cpu/showreel/main/showreel-2026-v2.mp4

curl -sS -o site-reel.mp4 "$SITE?cb=$TS"
curl -sS -o repo-v2.mp4 "$REPO?cb=$TS"

probe() {
  ffprobe -v error -select_streams v:0 -show_entries stream=width,height,r_frame_rate,nb_frames -show_entries format=duration -of csv=p=0 "$1" | tr '\n' ' '
}
ssim() { # $1 first, $2 second, $3 optional scale filter
  if [ -n "${3:-}" ]; then
    ffmpeg -nostats -hide_banner -i "$1" -i "$2" -lavfi "[0:v]$3[a];[1:v]$3[b];[a][b]ssim" -f null - 2>&1
  else
    ffmpeg -nostats -hide_banner -i "$1" -i "$2" -lavfi "[0:v][1:v]ssim" -f null - 2>&1
  fi | grep -o 'All:[0-9.]*' | head -1 | cut -d: -f2
}

echo "site_reel_sha256  $(sha256sum site-reel.mp4 | cut -d' ' -f1)"
echo "repo_v2_sha256    $(sha256sum repo-v2.mp4 | cut -d' ' -f1)"
echo "site_reel_probe   $(probe site-reel.mp4)"
echo "repo_v2_probe     $(probe repo-v2.mp4)"
echo "ssim_native       $(ssim site-reel.mp4 repo-v2.mp4)"
echo "ssim_540p         $(ssim site-reel.mp4 repo-v2.mp4 'scale=540:960')"
