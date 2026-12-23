#!/bin/bash
# Simulates a finished layout with its delays, cold, typical and hot. Needs Icarus Verilog 12 or later and the IHP cell library.
# usage: PDK=path/to/IHP-Open-PDK run_layout.sh netlist fast.sdf typ.sdf slow.sdf      (no arguments: the trial layout)
cd "$(dirname "$0")/../.."; T=test/layout; W=$(mktemp -d); V=${PDK:-../pdk}/ihp-sg13cmos5l/libs.ref/sg13cmos5l_stdcell/verilog; bad=0
[ $# = 4 ] || set -- layout/trial/herald.nl.v layout/trial/herald_{fast,typ,slow}.sdf
python3 $T/check_ring.py "$1" "$3" || bad=1
python3 $T/sim_cells.py $V/sg13cmos5l_stdcell.v $W/cells.v && python3 $T/flatten_names.py $W "$@" || exit 1
# One step of the ring at each corner, in ns, from the transistor-level simulation of its layout (ring/RESULTS.md).
declare -A D=([fast]=0.061 [typ]=0.083 [slow]=0.127)
one() { for t in sweep top; do iverilog -g2012 -gspecify -DGL -DRING_DLY=${D[$1]} "-DSDF=\"$W/$1.sdf\"" "-DOUT=\"$W/$1.txt\"" -s tb -o $W/$t$1 $T/tb_$t.v src/ring/herald_ring_model.v $W/gl.v $W/cells.v $V/sg13cmos5l_udp.v; done
  { echo "== $1"; vvp $W/sweep$1 > /dev/null; python3 $T/sweep.py $W/$1.txt; vvp $W/top$1 | grep -E "PASS|FAIL|INFO"; } > $W/$1.res 2>&1; }
for c in fast typ slow; do one $c & done; wait
for c in fast typ slow; do grep -vE "^PASS  [^s]" $W/$c.res; echo "$c: $(grep -c ^PASS $W/$c.res) passed, $(grep -c ^FAIL $W/$c.res) failed"
  grep -q "PASS  summary" $W/$c.res && grep -q "whole-lap errors 0 of 1200, beyond 1.7 steps 0$" $W/$c.res || bad=1; done
[ $bad = 0 ] && echo "PASS  layout" || echo "FAIL  layout"; exit $bad
