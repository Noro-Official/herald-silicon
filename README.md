# Herald on silicon

A two-tile Tiny Tapeout design for the IHP 27a run (process sg13cmos5l, submissions close 8 March 2027). See [docs/info.md](docs/info.md).

Status: designed and simulated, not submitted or made. The RTL, tests, proofs and trial layout were written by Claude, an AI system, for the Herald project.

## Results

From the official Tiny Tapeout build of 23 December 2026. All of these are simulations. No chip exists yet.

| | Cold, fast | Typical | Hot, slow |
|---|---|---|---|
| Timing step | 30 ps | 45 ps | 71 ps |
| Worst error, 150 random gaps from 0 to 9 ns | 32 ps | 77 ps | 126 ps |
| Tests passed | 26 of 26 | 26 of 26 | 26 of 26 |

Two tiles, 60% full. No design-rule, antenna or layout-versus-schematic errors. Tiny Tapeout's precheck passes.

## Files

- `src/` the design. `cells.v` holds the hand-picked gates.
- `test/` the test Tiny Tapeout runs. `test/layout/` simulates a finished layout with its delays at three corners.
- `formal/run_all.sh` three proofs, then five planted faults that they must catch.
- `layout/` scripts for the trial layout with OpenROAD.

Every push builds the chip on GitHub, checks that the ring still has 15 gates with nothing inserted, and simulates the finished layout. Those simulations use the extracted gate delays and leave out the wire delays, which are at most 9 ps in the timing block.

`docs/herald_chip.png` and `layout/trial/` come from an earlier trial layout made with an older OpenROAD, not from the official build.
