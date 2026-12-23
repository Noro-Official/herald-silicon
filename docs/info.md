## How it works

The chip raises HOLD for a set time when it has reason to think a particle has hit. In the Herald project HOLD would ask a quantum computer to wait before a sensitive step. There are two reasons it accepts:

- **A muon pair.** Two detectors, X and Y, sit one above the other. A cosmic-ray muon goes through both within a few nanoseconds. The chip times the gap with a hand-drawn ring of 15 gates.
- **A burst in the syndrome.** Put the number of detection events of each round on the eight SYNDROME_COUNT pins, then pulse ROUND_MARK. HOLD rises if two neighbouring rounds add up to the threshold.

HOLD is never longer than its setting, or than 10,000 clocks (200 us at 50 MHz). Holds are off after reset. They need the ARM pin and a register bit. Every setting is stored three times and voted, and so are the timers. Reasons, results and limits are in [DESIGN.md](DESIGN.md).

## How to test

Clock at 50 MHz. SPI mode 0, SCK at most 8 MHz, 16 bits: write flag, 7-bit address, 8-bit data.

| Address | Meaning |
|---|---|
| 0 | bit 0 holds on; bit 1 self-test mode; bit 2 fire; bits 4 to 6 gap in clocks |
| 1, 2 | pairing window in steps, low byte then high 2 bits |
| 3, 4 | hold length in clocks, low byte then high 6 bits |
| 5, 6 | latest clock after a round mark at which a hold may start |
| 7 | ring setting, 0 fast to 7 slow. 4 or 5 is steadiest at room temperature. Calibrate again after a change |
| 18 | syndrome threshold for two rounds together. 0 switches it off |
| 8 | ID, 48h |
| 9 | busy, last event single, X first, armed, hold, timers have disagreed |
| 10, 11 | last gap in steps |
| 14 to 17 | counts of pairs, others, refusals, holds (wrap at 256) |

1. Read address 8. It should be 48h.
2. Write 02h, then 06h, to address 0 with a gap of 1 to 7 clocks in bits 4 to 6. Read the gap each time. A straight line through the results gives the picoseconds per step.
3. Set the window from that result. Do it again when the temperature changes.
4. Set ARM high, pulse ROUND_MARK, and send two pulses.

After each event the chip is busy for under 0.8 us and ignores new pulses.

## External hardware

Two detectors with 3.3 V logic pulses. For testing, a second microcontroller or the self-test is enough.
