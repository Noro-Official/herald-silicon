# Herald on silicon: design document

Version of 23 December 2026, branch `custom-ring`. Everything here is simulated. No chip exists. The design, layout, code, proofs and this document were written by Claude, an AI system, for the Herald project.

## 1. What the chip is for

A particle hit on a superconducting quantum chip causes a burst of errors that lasts many rounds. The `breakwater` library shows that keeping a lattice-surgery merge open while the burst decays can protect the result. Someone has to say "hold", quickly and never by mistake for long. This chip does that, from either of two inputs:

1. **A muon pair.** Two detectors fire within a few nanoseconds. The chip times the gap.
2. **The syndrome itself.** The control computer gives the number of detection events in each round. The chip fires when two neighbouring rounds add up to a threshold. This is the rule of `DetectionCountTrigger` in `breakwater`.

| Requirement | Result | Where it is checked |
|---|---|---|
| Decide within one 1 us round | 60 to 80 ns after a syndrome round, 238 to 258 ns after a muon pair | simulation of 100 clock phases each |
| Hold length exact, never above 200 us | proved, with any one of three timers corrupted on every clock | `formal/hold.sby` |
| Same decision as `breakwater` | 9,000 simulated CNOTs at distance 5, 7 and 9: no disagreement on whether or in which round | `test/breakwater` |
| One flipped flip-flop never lengthens or starts a hold | no case in 8,600 flips of a finished layout. 69 flips made a hold go missing | `test/layout/strike.py` |

The 9,000 CNOTs include weak impacts, of which the library itself catches only 19 to 61%, so close calls are covered. A chip with an off-by-one threshold, made on purpose, fails 180 of 3,000.  The stored syndrome count carries a parity bit, and it is proved that no single flip in it can start a hold (`formal/syndrome.sby`).

## 2. The time converter

`start` releases a ring of 15 gates. `stop` photographs all 15 stages at once, through 15 taps, and a counter keeps the laps. One step is one gate delay. The ring runs only while it measures. `stop` passes through a fixed delay of about 0.4 ns, so that the ring has always started when the photograph is taken. Without it, gaps below about two steps all read as zero in some layouts. The self-test measures this delay and removes it.

The state of the art in the same 130 nm generation is the multipath gated ring oscillator of Straayer and Perrott (IEEE JSSC 44, 1089, 2009), with 6 ps per stage. This ring is 14 times coarser in its fast setting. It has no multipath stages and no noise shaping. It does not need them: scintillator light and the photosensor are expected to limit the timing long before the chip does.

### Budget for one gap of 2 ns

| Source | Fast setting (83 ps) | Steady setting (113 ps) |
|---|---|---|
| Rounding, step / sqrt(12) | 24 ps | 33 ps |
| Supply ripple of 24 mV at 50 MHz | 57 ps | 28 ps |
| **Together** | **62 ps** | **43 ps** |
| Thermal jitter | not simulated yet | not simulated yet |

At 10 ns the two settings are almost equal at 50 MHz (179 and 171 ps), and at 20 MHz the steady one is better (117 against 259 ps). At 200 MHz the steady setting is worse than plain library gates (70 against 2 ps), because the ripple reaches the bias lines while a fast ring averages it away. So the steady setting helps against slow supply changes, not against all noise.

## 3. The delay cell, and why

| Choice | Reason |
|---|---|
| Current-starved stage, not a plain inverter | its delay can be set, and its supply sensitivity can be cancelled |
| Peaking current source for the bias | a simple resistor bias gave no benefit: sensitivity -1.84, against -2.02 for plain inverters. The peaking source makes the current fall slightly as the supply rises. It needs two transistors and two resistors, and no start-up circuit |
| Eight settings chosen by a switch, not a control-voltage pin | the tile has no analog pin. The switch carries no current, so its resistance does not matter |
| All 15 stages identical, including the start transistor | in the ring of library gates the odd first gate makes one step twice as long as the rest. Here the widest step is 14% off |
| Stages folded into one row: 0, 14, 1, 13, 2 ... | every wire is one or two places long |
| Starts in setting 0 | the steady setting slows to over 600 ps per step on a slow chip at -40 C |

Not possible on a Tiny Tapeout tile: separate supply pins for the ring. It shares the chip's supply. It does have a guard ring, its own supply trunks, 2.6 pF of bias capacitors (by hand estimate) and a corner of the chip to itself.

## 4. Layout

`ring/draw.py` places every shape by coordinate, 50.4 x 37.8 um. The 15 output buffers are library cells.

- Design rules: no violations, in the foundry's KLayout deck and in Magic. Magic caught contact mistakes that the first check did not report.
- Layout against schematic: match uniquely (Magic and Netgen). This check found two wiring mistakes in the first drawing.
- Extraction: 275 devices and their wire capacitance. The wires make the ring 40% slower than its schematic. Wire resistance is not included.

## 5. Corners, temperature and Monte Carlo

643 runs of the extracted netlist in ngspice with the foundry's PSP models. `ring/results.csv` has every one.

![Ring corners](ring_corners.png)

*a, step at five process corners. Marks: 27 C, 1.2 V. Bars: 1.08 to 1.32 V and -40 to 125 C, or 27 to 125 C for the steady setting. b, step against temperature. c, supply sensitivity against setting. d, 100 simulated chips each.*

| Typical chip, 27 C, 1.2 V | Step | All corners, -40 to 125 C, +-10% supply |
|---|---|---|
| Library gates | 53 ps | 35 to 86 ps |
| Hand-drawn, fast setting | 83 ps | 57 to 147 ps |
| Hand-drawn, steady setting | 113 ps | 61 to over 770 ps. One point did not run |

The steady setting varies by 13 ps from chip to chip (process) and 2 ps from mismatch. The setting that cancels supply drift moves with temperature: about 3 at 0 C, between 4 and 5 at 27 C, and between 6 and 7 at 60 C. The self-test measures the step against the crystal clock, so the chip can be recalibrated at any time.

## 6. Radiation

82 bits decide whether, when and how long the chip holds. Each is kept in three flip-flops with a majority vote, and repaired on the next clock. Three timers vote on the hold itself. A timer that finds itself running alone stops one clock later. The copies of one bit are placed at least 10 um apart, and so are the timers, so that one particle is unlikely to reach two. `layout/spread.py` checks this in every build. The logic between them is not triplicated. The single-timer rule was added because a flip test showed that a hidden error could otherwise wait up to 200 us for a second one.

## 7. Room

The two tiles are 89% full, and the hand-drawn ring takes 3% of them. There is no room for a second ring.

## 8. What is not done

- Jitter, and linearity (DNL and INL) with mismatch.
- Wire resistance in the ring.
- Anything at 77 K. The foundry's models are not made for it.
- Rings of different lengths and gate types. This tile has room for one, so gate delays cannot be separated.
- Silicon.
