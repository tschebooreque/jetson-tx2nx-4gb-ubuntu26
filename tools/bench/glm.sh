#!/bin/bash
# glmark2 and glmark2-es2, 3 runs each, 800x600 window, vsync off. Usage: glm.sh OUTDIR (as the X user or root with XAUTHORITY set)
D=$1; mkdir -p $D; export DISPLAY=:0 __GL_SYNC_TO_VBLANK=0 vblank_mode=0
for b in glmark2 glmark2-es2; do for i in 1 2 3; do
  $b -s 800x600 > $D/$b-$i.txt 2>&1; echo "$b run $i: $(grep -o 'Score: [0-9]*' $D/$b-$i.txt)"; done; done | tee $D/summary.txt
