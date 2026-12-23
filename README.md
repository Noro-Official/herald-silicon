# Herald on silicon

A two-tile Tiny Tapeout design for the IHP 27a run (process sg13cmos5l, submissions close 8 March 2027). See [docs/info.md](docs/info.md).

Status: designed and simulated, not submitted or made. The RTL, ring layout, tests, proofs and documents were written by Claude, an AI system, for the Herald project.

This branch has the hand-drawn delay ring and the syndrome trigger. Start with [docs/DESIGN.md](docs/DESIGN.md): what it does, why each choice was made, corner results and limits.

## Files

- `src/` the design. `cells.v` holds the hand-picked gates.
- `test/` the test Tiny Tapeout runs. `test/layout/` simulates a finished layout with its delays at three corners.
- `ring/` the hand-drawn ring: `draw.py` makes the layout, `sch.py` the schematic, `check.sh` compares them, `sim.py` simulates it, `results.csv` has every run.
- `formal/run_all.sh` four proofs, then planted faults that they must catch.
- `test/unit/` the voted timers against a Python model, in Verilator. `test/breakwater/` the chip against the breakwater library.
- `layout/spread.py` keeps the copies of each voted bit apart. The rest of `layout/` is an earlier trial layout.

Every push builds the chip and runs all of this on GitHub.

`docs/herald_chip.png` and `layout/trial/` come from an earlier trial layout made with an older OpenROAD, not from the official build.
