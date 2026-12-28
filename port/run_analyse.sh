#!/usr/bin/env bash
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
python3 $YSD/port/analyse.py $YS_HOME/reference $YS_HOME/analysis.pickle
