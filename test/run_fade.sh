#!/usr/bin/env bash
# every frame of a few scene changes: border and status area must stay lit and unbroken
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
T=$YSD/test; O=$YS_HOME/test/fade; mkdir -p "$O" "$YS_HOME/test/homef"; rm -f "${O:?}"/*
YS_OUT=$O YS_VARS=$YS_HOME/build/vars.txt timeout 60 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/homef $YS_HOME/build/ys-snes.sfc $T/fade.lua 55 > /dev/null 2>&1
python3 - "$O" <<'PY'
import sys, glob, os, numpy as np
from PIL import Image
o = np.array(Image.open((os.environ['YS_HOME'] + '/states/field.ppm')).convert('RGB')).astype(int); q = lambda a: np.round(a / 255 * 7).astype(int); b = np.vstack([q(o[11:27, 40:296]), q(o[155:171, 40:296])])
bad = dark = n = noname = 0; last = None; run = longest = 0
for f in sorted(glob.glob(sys.argv[1] + '/*.png')):
    a = np.array(Image.open(f).convert('RGB')); a = a[(a.shape[0] - 224) // 2:][:224] >> 5; n += 1
    bad += bool((np.vstack([a[:16], a[144:160]]) != b).any()); d = not a[16:144].any(); dark += d; run = run + 1 if d else 0; longest = max(longest, run)
    noname += not a[172:180, 8:136].any()
print(f'{n} frames in a row: {bad} with a wrong border, {noname} without the life line; field fully dark in {dark}, at most {longest} in a row')
PY
