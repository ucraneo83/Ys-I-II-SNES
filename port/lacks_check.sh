#!/usr/bin/env bash
# lacks_check.sh RUN ...   the logs of lacks.lua judged: pieces of figures that did not come into a picture. A few when somebody new appears are normal (both whole playthroughs of 2026-12-31: at most 10 of 60 pictures in one second);
# more than 15 in a second, or more than 8 in three seconds running, mean that the places run out. Says only what is wrong; nothing = right
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
for d in "$@"; do f=$YS_HOME/test/$d/lacks.txt; [ -e "$f" ] || { echo "$d: no log of missing pieces"; continue; }
awk -v d="$d" '{n = $NF; t = int($1 / 60); run = (n > 8 && t == last + 1) ? run + 1 : (n > 8 ? 1 : 0); last = t; if (n > 15 || run >= 3) {if (!bad) print d ": pieces of figures are missing: picture " $0 " of 60"; bad = 1}}' "$f"; done
