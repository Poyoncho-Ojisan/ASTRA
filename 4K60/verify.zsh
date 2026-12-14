#!/bin/zsh
set -euo pipefail
here=${0:A:h}
movie=${1:-"$here/../ASTRA.mp4"}
work=$(mktemp -d)
trap 'rm -f "$work/audit" "$work/frames.txt"; rmdir "$work"' EXIT
clang -O3 -fobjc-arc -Wno-deprecated-declarations -framework AVFoundation -framework Foundation -framework CoreMedia -framework CoreVideo "$here/audit.m" -o "$work/audit"
"$work/audit" "$movie" 18000 >"$work/frames.txt"
python3 - "$movie" "$work/frames.txt" <<'PY'
import sys, json, subprocess
from pathlib import Path
from fractions import Fraction
movie, frames = sys.argv[1:]
probe = ['ffprobe', '-v', 'error']
meta = json.loads(subprocess.check_output(probe + ['-show_streams','-of','json',movie]))
v,a = meta['streams']
assert (v['width'], v['height'], v['pix_fmt']) == (3840,2160,'yuv420p10le')
assert v['profile']=='Main 10' and v['codec_tag_string']=='hvc1'
assert all(v[k]=='bt709' for k in ['color_primaries','color_transfer','color_space'])
assert v['r_frame_rate'] == v['avg_frame_rate'] == '60/1'
assert all(float(s['duration'])==300 and float(s['start_time'])==0 for s in (a,v))
assert a['codec_name']=='aac' and a['channel_layout']=='stereo' and a['sample_rate']=='48000'
pts = subprocess.check_output(probe + ['-select_streams','v:0','-show_entries','packet=pts,duration','-of','csv=p=0',movie])
pairs = sorted(tuple(map(int,line.split(b','))) for line in pts.splitlines())
tick = 1/Fraction(v['time_base'])/60
assert len(pairs)==18000 and all(t==k*tick and d==tick for k,(t,d) in enumerate(pairs))
data=[row.split() for row in Path(frames).read_text().splitlines()]
assert len(data)==len(set(row[-1] for row in data))==18000
print('3840 x 2160, 60/1 fps, 300 seconds, 18,000 distinct luma grids, stereo AAC at 48 kHz')
PY
