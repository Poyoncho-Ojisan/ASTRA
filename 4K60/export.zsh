#!/bin/zsh
# One new folder per export. Preserve the previous film and masters.
set -euo pipefail
here=${0:A:h}
out=${1:-"$here/Export-$(date +%Y%m%d-%H%M%S)"}
mkdir "$out"
cd "$out"
cp "$here/render.m" "$here/render.metal" .
python3 "$here/soundtrack.py" "$here/../ASTRA.command" >audio.log
clang -O3 -fobjc-arc -framework Metal -framework Foundation render.m -o render
./render 0 18000 1 3 2>metal.log | ffmpeg -hide_banner -nostdin -v warning -nostats -xerror -n \
 -f rawvideo -pixel_format p010le -video_size 3840x2160 -framerate 60 -i pipe:0 -i audio.m4a \
 -map 0:v:0 -map 1:a:0 -fps_mode passthrough -c:v hevc_videotoolbox -profile:v main10 -pix_fmt p010le -tag:v hvc1 -b:v 200M -g 120 \
 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range tv -c:a copy \
 -metadata title=ASTRA -metadata comment="4K UHD 60p | 998-byte stereo edition | direct Metal render" -video_track_timescale 60000 \
 -progress progress.log -movflags +faststart video-original.mp4 2>encode.log
# Explicit BT.709 signalling in both HEVC and MP4, without re-encoding.
ffmpeg -hide_banner -v warning -nostdin -n -xerror -i video-original.mp4 -map 0 -c copy \
 -bsf:v hevc_metadata=colour_primaries=1:transfer_characteristics=1:matrix_coefficients=1:video_full_range_flag=0 \
 -tag:v hvc1 -color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range tv -video_track_timescale 60000 -movflags +faststart+write_colr ASTRA.mp4
zsh "$here/verify.zsh" "$PWD/ASTRA.mp4"
