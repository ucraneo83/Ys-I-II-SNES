#!/usr/bin/env bash
# show_story.sh SESSION [FROM-LINE TO-LINE]   the .story of a recording (scan_story.sh) without experience and menu cursors
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
sed 's/ level [0-9]*$//; s/ level [0-9]* / /; s/ 2C76=..//g' $YS_HOME/loop/session_$1.story | grep -v ": *$" | cut -d' ' -f2- | sed 's/ scene / s/; s/ cell / /; s/ gold / g/; s/ hp / h/' | sed -n "${2:-1},${3:-999}p"
