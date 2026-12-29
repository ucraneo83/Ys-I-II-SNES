#!/usr/bin/env bash
# slot.sh COMMAND ...   the gate for everything heavy in the test round: two at a time (JOBS=1: one), and only one while the load of the machine is over 9
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
L=$YS_HOME; while :; do
  exec 7> $L/slot1.lock; flock -n 7 && break; exec 7>&-
  if [ "${JOBS:-2}" != 1 ] && [ $(cut -d. -f1 /proc/loadavg) -lt 9 ]; then exec 7> $L/slot2.lock; flock -n 7 && break; exec 7>&-; fi; sleep 2; done
"$@"
