"""Syndrome counts from the breakwater library for the chip to judge, with the library's own decision for each shot.
usage: make_vectors.py distance shots out.hex        Needs breakwater-qec[open].
Uses the library's open lattice-surgery model with seeds of its own. It does not touch any pre-registered study."""
import sys
import numpy as np
from breakwater_qec.hold.own_data import ReplayConfig, _Replay
from breakwater_qec.hold.schedule import CnotSchedule, DetectionCountTrigger
from breakwater_qec.open_model.noise import add_noise

d, shots, out = int(sys.argv[1]), int(sys.argv[2]), sys.argv[3]
SEED = 20261223_00 + d
sch = CnotSchedule(d)
rep = _Replay(ReplayConfig(distance=d))
co = rep.compiled[("normal", "Z")]


def counts(burst, n, seed):
    c = add_noise(co, rep.cfg.p, burst) if burst else add_noise(co, rep.cfg.p)
    xy = c.get_detector_coordinates()
    t = np.asarray([xy[i][-1] if xy[i] else -1 for i in range(c.num_detectors)]).astype(int)
    s = c.compile_detector_sampler(seed=seed).sample(n)
    return np.stack([s[:, t == r].sum(1) for r in range(sch.rounds)], 1)


trig = DetectionCountTrigger.calibrate(counts(None, 20000, SEED), sch)          # at most 1% false alarms, the library's default
# impacts weak enough that the library itself often misses them, so that close calls are tested
quiet, hit = counts(None, shots, SEED + 1000), counts(rep.burst(tau=50, scale=0.012), shots, SEED + 2000)
last = trig.decision_round(sch)
c = np.concatenate([quiet, hit])
fires = trig.fires(c, sch)
w = c[:, : last + 1].copy()
w[:, 1:] += c[:, :last]
first = np.where(fires, (w >= trig.threshold).argmax(1), 255)
assert ((w >= trig.threshold).any(1) == fires).all() and trig.threshold <= 255
print(f"INFO  d={d}: threshold {trig.threshold}, decision round {last}; the library holds {fires[:shots].mean():.1%} of quiet shots and {fires[shots:].mean():.1%} of impacts")
with open(out, "w") as f:                                                       # threshold, rounds, shots; then per shot: first firing round, counts
    f.write(f"{trig.threshold:x} {last + 1:x} {len(c):x}\n")
    for a, r in zip(first, np.minimum(c[:, : last + 1], 255)):
        f.write(" ".join(f"{v:x}" for v in (a, *r)) + "\n")
