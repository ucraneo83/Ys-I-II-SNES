#!/usr/bin/env bash
# run_visit.sh NAME SCENE ENTRY "KEYS" "FRAMES" ["FROM TO STEP" of extra presses of button I]    a played stretch, from any entry of a scene
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
k="$4"; if [ -n "$6" ]; then read a b c <<< "$6"; for ((i = a; i < b; i += c)); do k="$k $i-$((i + 2)) a,"; done; fi
YS_SCENE=$2 YS_ENTRY=$3 bash $YSD/port/run_look.sh $1 "$k" "$5" | cut -c1-175
