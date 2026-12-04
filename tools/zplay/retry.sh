#!/bin/bash
# retry.sh DIR TARGET MAXTRIES: from Carousel Room, go DIR until TARGET room
d=$1; tgt=$2; n=${3:-12}
declare -A back=([Marble Hall]=south [Cobwebby Corridor]=northeast [Cool Room]=southeast [Path Near Stream]=southwest [Topiary]=west)
for ((i=1;i<=n;i++)); do
  out=$(./zk g "$d")
  room=$(echo "$out" | grep -A1 'disorienting' | tail -1)
  [[ -z $room ]] && room=$(echo "$out" | sed -n 2p)
  echo "try $i: $room"
  [[ $room == "$tgt"* ]] && { echo "$out"; exit 0; }
  b=${back[$room]}
  [[ -z $b ]] && { echo "$out"; echo "UNKNOWN ROOM"; exit 1; }
  ./zk g "$b" >/dev/null
done; exit 2
