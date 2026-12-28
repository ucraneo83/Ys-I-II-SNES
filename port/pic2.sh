#!/usr/bin/env bash
# pic2.sh NAME ...   stretches of windows2.txt: our field against the original's pictures, dot by dot -> reference/dots_NAME.png
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
export YS_BOOK=2 YS_BUILD=$YS_HOME/ii/build; P=$YSD/port
for n in "$@"; do set -- $(grep "^$n " $P/windows2.txt | sed 's/ *#.*//'); echo "=== $n"; DOTLIMIT=${DOTLIMIT:-150} DELAYS=${DELAYS:-1,2} bash $P/run_dots.sh $n $2 11 | cut -c1-260; done
