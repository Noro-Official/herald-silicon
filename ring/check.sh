#!/bin/bash
# Redraws the ring and checks that the files in src/ring are what comes out; then design rules, layout against schematic, and wire extraction.
# Needs PDK_ROOT, klayout (with its Python module), magic and netgen on PATH.
cd "$(dirname "$0")"; R=$PWD; W=$(mktemp -d); T=$PDK_ROOT/ihp-sg13cmos5l/libs.tech; export RING_GDS=$R/../src/ring/herald_ring.gds; bad=0
say() { [ "$1" = 0 ] && echo "PASS  $2" || { echo "FAIL  $2"; bad=1; }; }
cd $W; python3 $R/draw.py > /dev/null; python3 - "$RING_GDS" herald_ring.gds <<'P'
import sys,klayout.db as db
a,b=db.Layout(),db.Layout();a.read(sys.argv[1]);b.read(sys.argv[2]);sys.exit(not db.LayoutDiff().compare(a,b))
P
say $? "the drawing script gives exactly the layout in src/ring"; diff -q herald_ring.lef $R/../src/ring/herald_ring.lef > /dev/null; say $? "and the same outline for the automatic tools"
QT_QPA_PLATFORM=offscreen klayout -b -r $T/klayout/tech/drc/ihp-sg13cmos5l.drc -rd input=$RING_GDS -rd topcell=herald_ring -rd report=$W/drc.lyrdb -rd no_recommended=true -rd density=false > drc.log 2>&1
[ -s drc.lyrdb ] && [ "$(grep -c '<item>' drc.lyrdb)" = 0 ] && grep -q "completed in" drc.log; say $? "design rules (foundry deck in KLayout): no violations"
for t in drc lvs pex; do magic -dnull -noconsole -rcfile $T/magic/ihp-sg13cmos5l.magicrc $R/extract_$t.tcl > $t.log 2>&1; done
grep -q 'DRC style is now' drc.log && ! grep -qE '^DRC [0-9]' drc.log; say $? "design rules (Magic, a second checker): no violations"
python3 $R/sch.py; sed 's/herald_flat/herald_ring/' lvs.spice > lay.spice
netgen -batch lvs "lay.spice herald_ring" "herald_ring_sch.spice herald_ring" $T/netgen/ihp-sg13cmos5l_setup.tcl lvs.rpt > lvs.log 2>&1; grep -q "Circuits match uniquely" lvs.rpt; say $? "layout against schematic (Magic and Netgen): match uniquely"
python3 - ring_pex.spice $R/ring_pex.spice <<'P'
import sys
def tot(f):
    L=open(f).read().splitlines();return sum(l[0]=='X' for l in L if l),sum(float(l.split()[3].rstrip('f')) for l in L if l[:1]=='C')
a,b=map(tot,sys.argv[1:]);print(f'INFO  {a[0]} transistors and resistors, {a[1]:.0f} fF of wires; the simulated file has {b[0]} and {b[1]:.0f}');sys.exit(a[0]!=b[0] or abs(a[1]/b[1]-1)>.03)
P
say $? "the simulated netlist is the extraction of this layout"; exit $bad
