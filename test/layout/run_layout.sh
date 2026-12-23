#!/bin/bash
# Simulates the finished layout with its delays at three corners. Needs Icarus Verilog 12 and the IHP cell library in ../pdk.
cd "$(dirname "$0")/../.."; W=/tmp/gl; mkdir -p $W; V=../pdk/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/verilog
python3 test/layout/sim_cells.py $V/sg13cmos5l_stdcell.v $W/cells.v; python3 test/layout/flatten_names.py layout/trial $W
for c in ${@:-fast typ slow}; do for t in sweep top; do
  iverilog -g2012 -gspecify -DGL "-DSDF=\"$W/$c.sdf\"" "-DOUT=\"$W/$c.sweep\"" -s tb -o $W/$t$c test/layout/tb_$t.v $W/gl.v $W/cells.v $V/sg13cmos5l_udp.v; done
  echo "== $c"; vvp $W/sweep$c > /dev/null; python3 test/layout/sweep.py $W/$c.sweep; vvp $W/top$c | grep -E "FAIL|INFO|summary"; done
