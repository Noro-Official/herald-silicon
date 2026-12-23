# Herald on silicon

A two-tile Tiny Tapeout design for the IHP 27a run (process sg13cmos5l, submissions close 8 March 2027). See [docs/info.md](docs/info.md).

Status: designed and simulated, not submitted or made. The RTL, tests, proofs and trial layout were written by Claude, an AI system, for the Herald project.

- `src/` the design. `cells.v` holds the hand-picked gates.
- `test/` the test Tiny Tapeout runs. `test/layout/` simulates the finished layout with its delays at three corners.
- `formal/run_all.sh` three proofs, then five planted faults that they must catch.
- `layout/` scripts for the trial layout with OpenROAD.

The trial layout used an older OpenROAD than Tiny Tapeout's own flow. Wire delays are estimates, not extracted. After the official build, repeat the `test/layout` runs on its netlist and check that the ring still has 15 gates with nothing inserted.
