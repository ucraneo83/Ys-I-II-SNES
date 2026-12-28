#!/usr/bin/env bash
# run_translate.sh [--report]   translate Ys I with the code of all its areas -> ~/ys/build/logic.asm, logic.json
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD/port; mkdir -p $YS_HOME/build
python3 $P/translate.py $YS_HOME/analysis.pickle $P/hooks.txt $YS_HOME/build/logic.asm $YS_HOME/build/logic.json ${AREAS:-$(bash $P/areas.sh)} "$@"
