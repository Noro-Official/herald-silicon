#!/bin/bash
# Runs the proofs, with radiation flipping one copy of any voted bit, or one whole timer, on every clock. Then plants faults on purpose to check
# that each proof would notice. Needs SymbiYosys.
cd "$(dirname "$0")"; bad=0
for p in hold settings control syndrome; do r=$(sby -f $p.sby 2>&1 | grep -c "DONE (PASS"); [ $r = 1 ] && echo "PASS  $p" || { echo "FAIL  $p"; bad=1; }; rm -rf $p; done
plant() { # file, edit, proof, description
  T=$(mktemp -d); mkdir $T/src $T/formal; cp ../src/*.v $T/src; cp *.sby *.v $T/formal; sed -i "$2" $T/src/$1
  if cmp -s ../src/$1 $T/src/$1; then echo "FAIL  fault was not planted: $4"; bad=1; return; fi
  (cd $T/formal; sby -f $3.sby > log 2>&1)
  if grep -q "failed assertion" $T/formal/log; then echo "PASS  proof notices: $4"; else echo "FAIL  proof missed: $4"; bad=1; fi; rm -rf $T; }
plant hold_timer.v 's/assign hold=(h.0.&h.1.)|(h.1.&h.2.)|(h.0.&h.2.);/assign hold=h[0]\&h[1];/' hold "one hit timer shortens the hold"
plant hold_timer.v 's/else if(hold) begin/else if(hold \& ~req) begin/' hold "a new request restarts the hold"
plant hold_timer.v 's/(len>HARD_MAX)?HARD_MAX:len/len/' hold "no hard limit"
plant vote.v 's/assign q=(c0&c1)|(c1&c2)|(c0&c2);/assign q=c0;/' settings "settings are kept without a vote"
plant vote.v 's/assign q=(c0&c1)|(c1&c2)|(c0&c2);/assign q=c0;/' control "control state is kept without a vote"
plant control.v 's/if(open) n_req=1;/if(seen) n_req=1;/' control "deadline ignored"
plant control.v 's/if(giveup|~near)/if(~near)/' control "a single hit is accepted as a pair"
plant hold_timer.v 's/|(hold&~voted)//' hold "a wrong timer runs on unseen"
plant syndrome.v "s/if(rst|~arm) n=9.d0; else if(mark)/if(mark)/" syndrome "an old round is still counted"
plant syndrome.v "s/&{8{good}}//" syndrome "a flipped count can start a hold"
exit $bad
