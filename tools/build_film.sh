#!/usr/bin/env bash
# build_film.sh SRC BUILD   the cutscenes for the cartridge: BUILD/film.bin, film.inc. FILMS: number = place in the list; name, first and last picture of the recording, pieces of the CD (picture=track)
export YSD=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd) YS_HOME=${YS_HOME:-$HOME/ys}
D=$1; B=$2; F=$YS_HOME/film; set -e; A=()
if [ -n "$YS_FILMS_FROM" ]; then cp $YS_FILMS_FROM/film.bin $YS_FILMS_FROM/film.inc $B/; exit; fi          # (the faulty versions of run_broken.sh: the cutscenes are those of the healthy one)
# the CD's player needs 1.7 to 2 seconds from the command to the first sound, and the pictures were made for that: pieces begin so much later than the command in the recording, less a quarter of a second that our own way takes
while read name from to tracks; do
  [ -s $F/$name.bin ] || { echo "$F/$name.bin is missing: port/record_all.sh $name" >&2; exit 1; }
  [ -s $F/$name.pickle ] && [ "$(cat $F/$name.range 2>/dev/null)" = "$from $to" ] && [ $F/$name.pickle -nt $D/tools/conv_film.py ] && [ $F/$name.pickle -nt $F/$name.bin ] || { nice python3 $D/tools/conv_film.py $F/$name.bin $F/$name $from $to 300 && echo "$from $to" > $F/$name.range || exit 1; }
  A+=("$F/$name.pickle:$tracks")
done <<'FILMS'
intro 201 8420 1546=21,end=8609
begin 2506 10060 3271=22
end 81401 92640 81727=28,85576=23
FILMS
A+=("$(bash $D/tools/build_title.sh $D)")
n=$(awk '{t += $4} END {print int((t + 213) / 214)}' $YS_HOME/stream/stream.txt); python3 $D/tools/film_pack.py $B/film.bin $B/film.inc $n $B/data2.bin.areas "${A[@]}"
