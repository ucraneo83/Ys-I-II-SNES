#!/usr/bin/env bash
# show_panels.sh NAME:COUNT ...   panels of ours beside the original -> reference/panels_NAME.png
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
P=$YSD; for x in "$@"; do python3 $P/port/panels.py $P/reference/panels_${x%%:*}.png ${x%%:*} ${x##*:}; done
