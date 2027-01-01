#!/bin/bash
# The disk controller and user_io_sd with a made up firmware: random reads and writes, images changed in
# the middle and resets. Every block carries its own number, and the bench counts the ones that go wrong.
#   sim/sd/run.sh lynx [seeds] [millions of clocks]        CALM=1: without changes      (Verilator)
set -e
cd "$(dirname "$0")/../.."; P=$PWD; K=${1:-lynx}; O=$(mktemp -d)
D="-DEVERY=600000 -DRESETS=3000000 -DHX=0 -DTOLD=200000 -DHEADER=0 -DNIMG=2"; SD="-DN=2"
case $K in
lynx) cp rtl/wd1793.sv $O; cp rtl/sd_guard.sv $O; SD="$SD -DWD=1 -DEDSK=0 -DCODE=4"; D="$D -DWD -DSIZE=819200 -DUNITS=1 -DSIDES=2 -DCYLS=80 -DSECS=10 -DFIRST=1 -DHOLD=8 -DCE=4";;
esac
cp rtl/user_io_sd.v $O; sed -i "s/1'b[zZ]/1'b1/" $O/user_io_sd.v
( sed -i "s/1'b[zZ]/1'b1/" $O/user_io_sd.v; [ -f $O/wd1793.sv ] && sed -i 's/if(EDSK) spt_addr  <= /if(EDSK) wd_spt_dummy.a <= /' $O/wd1793.sv && sed -i 's/wd_spt_dummy.a <= .*/ed.spt_addr <= (side ? spt_size>>1 : 8'"'"'d0) + disk_track;/; s/^\tif(EDSK) begin$/\tif(1) begin : ed/' $O/wd1793.sv ) || true
( [ -f $O/wd1793.sv ] && ! grep -qE '^reg +buff_wr' $O/wd1793.sv && sed -i -E 's/^\t\treg (  )?buff_wr;//; 0,/^generate/s/^generate/reg buff_wr = 0;\ngenerate/' $O/wd1793.sv ) || true
cd $O; verilator --cc --exe --build -O3 --x-assign unique --x-initial unique -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-BLKANDNBLK -Wno-COMBDLY --top-module sd_tb $SD --Mdir obj -CFLAGS "-O2 -w $D" $P/sim/sd/sd_tb.sv $(ls *.sv *.v 2>/dev/null) $P/sim/sd/sd_tb.cpp > log 2>&1 || { grep -A4 -E '%Error|error:' log; exit 1; }
for s in $(seq ${2:-2}); do obj/Vsd_tb $s ${3:-40}; done
