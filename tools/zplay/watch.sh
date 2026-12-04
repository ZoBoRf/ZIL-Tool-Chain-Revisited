#!/bin/bash
# Open an st window (80x25, Liberation Mono 18) that watches Claude's tmux session "zork".
# Read-only; run "watch.sh rw" to be able to type too.
RO=-r; [[ $1 == rw ]] && RO=
${ST:-st} -g 80x25 -t "ITS (Claude)" \
  -f "Liberation Mono:pixelsize=18:antialias=true:autohint=true" \
  -e tmux attach $RO -t zork &
