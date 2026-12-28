#!/usr/bin/env bash
# run_crash.sh SCENE [LIFE [ARM_FRAME [LAST_FRAME]]]   how does the program get into a crash? the last steps, with the names of the routines
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
O=${YS_DIR:-$YS_HOME/test/crash_$1}; mkdir -p $O $YS_HOME/test/home_crash_$1
YS_SCENE=$1 YS_LIFE=${2:-0} YS_ARM=${3:-60} YS_END=${4:-1500} YS_OUT=$O YS_VARS=$YS_HOME/build/vars.txt timeout 60 ${YS_EMU:-$HOME/emu/harness}/${MESEN:-mesenh-exlo} $YS_HOME/test/home_crash_$1 $YS_HOME/build/ys-snes.sfc $YSD/port/crash.lua 55 > $O/log.txt 2>&1
python3 - $O/crash.txt $YS_HOME/build/prog.sym <<'PY'
import bisect, re, sys
L = open(sys.argv[1]).read().split('\n'); s = sorted((int(m[1] + m[2], 16), m[3]) for l in open(sys.argv[2]) if (m := re.match(r'(\w\w):(\w{4}) ([A-Za-z]\w+)$', l.strip()))); k = [x[0] for x in s]
print(L[0]); out = []; last = None
for x in L[1].split():
    a = int(x, 16); a0 = a if a >> 16 not in (0x80,) else a; q = bisect.bisect_right(k, a) - 1; n = f'{s[q][1]}+{a - s[q][0]:X}' if q >= 0 and s[q][0] >> 16 == a >> 16 else x; r = n.split('+')[0]
    if r != last: out.append(n); last = r
    else: out[-1] = out[-1].split('..')[0] + '..' + n.split('+')[1]
print(' > '.join(out[-14:])); print('\n'.join(L[2:]))
for m in re.finditer(r'(\w\w):(\w{4})/(\w\w)', L[2]):
    for b in (0xA1, 0xA2, 0xA6, 0xAE) if int(m[3], 16) == 0x86 else ({0x81: 0xA1, 0x82: 0xA2}.get(int(m[3], 16), 0xA1),):
        a = b << 16 | int(m[2], 16); q = bisect.bisect_right(k, a) - 1; print(f'  task {m[1]} {m[2]} bank {m[3]}: in {b:02X} {s[q][1]}+{a - s[q][0]:X}')
PY
