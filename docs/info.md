## How it works

Two particle detectors, X and Y, sit one above the other. A cosmic-ray muon goes through both within a few nanoseconds. The chip measures the gap between the two pulses. If they are close enough, and there is still time to act, it raises HOLD for a fixed time. In the Herald project HOLD would ask a quantum computer to wait before a sensitive step.

**Timing.** A ring of 15 gates starts with the first pulse. The second pulse photographs all 15 nodes at once, and a counter keeps the laps. One step is one gate delay: about 31, 50 or 82 ps in the cold, typical and hot simulations of the finished layout. Gate delay changes with temperature, so the chip makes two test pulses a known number of clock periods apart. Reading those turns steps into time.

**Safety of HOLD**

- Two separate timers must agree, so upsetting either one can only shorten a hold or stop it from starting. This is proved for any bit flips in one timer, on any clock.
- No hold is longer than its setting, or longer than 10,000 clocks (200 us at 50 MHz).
- A new request cannot extend or restart a hold.
- No hold starts after the deadline. If the round marks stop, holds stop.
- Holds are off after reset. They need the ARM pin and a register bit.

Not covered: upsets in the settings, the state machine or the final gate, and one strike that hits both timers. In the trial layout the two timers touch at one corner, so they should be moved apart.

## How to test

Clock at 50 MHz. SPI mode 0, SCK at most 8 MHz, 16 bits: write flag, 7-bit address, 8-bit data.

| Address | Meaning |
|---|---|
| 0 | bit 0 holds on; bit 1 self-test mode; bit 2 fire; bits 4 to 6 gap in clocks |
| 1, 2 | pairing window in steps, low byte then high 2 bits |
| 3, 4 | hold length in clocks, low byte then high 6 bits |
| 5, 6 | latest clock after a round mark at which a hold may start |
| 8 | ID, 48h |
| 9 | busy, last event single, X first, armed, hold, timers have disagreed |
| 10, 11 | last gap in steps |
| 12, 13 | the last photograph of the 15 nodes |
| 14 to 17 | counts of pairs, others, refusals, holds (wrap at 256) |

1. Read address 8. It should be 48h.
2. Write 02h, then 06h, to address 0 with a gap of 1 to 7 clocks in bits 4 to 6. Read the gap each time. A straight line through the results gives the picoseconds per step.
3. Set the window from that result. Do it again when the temperature changes.
4. Set ARM high, pulse ROUND_MARK, and send two pulses.

After each event the chip is busy for under 0.8 us and ignores new pulses.

## External hardware

Two detectors with 3.3 V logic pulses. For testing, a second microcontroller or the self-test is enough.
