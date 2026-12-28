#!/usr/bin/env bash
# file numbers of Ys I's areas, as a list for the translator
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
python3 - <<'PY'
import sys; import os; sys.path.insert(0, os.environ['YSD'] + '/tools')
from ysscenes import *
import os
T = scene_table(open((os.environ['YS_HOME'] + '/reference/ys_pce_data.bin'), 'rb').read()); print(','.join(f'{f:02X}' for f in sorted({f for i, (f, k) in enumerate(T) if playable(T, i)})))
PY
