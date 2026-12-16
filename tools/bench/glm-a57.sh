#!/bin/bash
# glmark2 x3 + glmark2-es2 x3 pinned to the A57 cores (as 18.04 isolcpus=1-2), screen on, then DPMS back.
D=$1; mkdir -p $D; export DISPLAY=:0 XAUTHORITY=/var/run/lightdm/root/:0 __GL_SYNC_TO_VBLANK=0 vblank_mode=0
xset dpms force on; xset s off -dpms
for b in glmark2 glmark2-es2; do for i in 1 2 3; do taskset -c 0,3,4,5 $b -s 800x600 > $D/$b-$i.txt 2>&1; echo "$b run $i: $(grep -o "Score: [0-9]*" $D/$b-$i.txt)" >> $D/summary.txt; done; done
/usr/local/sbin/tx2nx-x-dpms; echo DONE >> $D/summary.txt
