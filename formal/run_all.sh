#!/bin/bash
# Runs the proofs, then plants faults on purpose to check that each proof would notice. Needs SymbiYosys.
cd "$(dirname "$0")"; bad=0
for p in hold_radiation hold_exact control; do r=$(sby -f $p.sby 2>&1 | grep -c "DONE (PASS"); [ $r = 1 ] && echo "PASS  $p" || { echo "FAIL  $p"; bad=1; }; rm -rf $p; done
plant() { # file, edit, proof, description
  T=$(mktemp -d); mkdir $T/src $T/formal; cp ../src/*.v $T/src; cp *.sby props.v $T/formal; sed -i "$2" $T/src/$1
  if cmp -s ../src/$1 $T/src/$1; then echo "FAIL  fault was not planted: $4"; bad=1; return; fi
  (cd $T/formal; sby -f $3.sby > log 2>&1)
  if grep -q "failed assertion" $T/formal/log; then echo "PASS  proof notices: $4"; else echo "FAIL  proof missed: $4"; bad=1; fi; rm -rf $T; }
plant hold_timer.v 's/wire y=a&b/wire y=a|b/' hold_radiation "one timer alone can hold"
plant hold_timer.v 's/else if(hold) begin/else if(hold \& ~req) begin/' hold_exact "a new request restarts the hold"
plant hold_timer.v 's/(len>HARD_MAX)?HARD_MAX:len/len/' hold_radiation "no hard limit"
plant control.v 's/if(open) req<=1;/if(seen) req<=1;/' control "deadline ignored"
plant control.v 's/if(giveup|~near)/if(~near)/' control "a single hit is accepted as a pair"
exit $bad
