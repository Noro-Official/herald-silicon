import random
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge

HARD_MAX = 10000


class Model:
    """What the hold must do, written from the specification: the hold lasts exactly min(len, HARD_MAX) clocks."""
    def __init__(self):
        self.left = 0

    def clock(self, rst, req, drop, length):
        if rst or drop:
            self.left = 0
        elif self.left:
            self.left -= 1
        elif req:
            self.left = min(length, HARD_MAX)
        return int(self.left > 0)


async def run(dut, clocks, lengths, seed):
    r = random.Random(seed)
    cocotb.start_soon(Clock(dut.clk, 20, "ns").start())
    dut.rst.value, dut.req.value, dut.drop.value, dut.len.value = 1, 0, 0, 0
    for _ in range(3):
        await FallingEdge(dut.clk)
    m, holds = Model(), 0
    for i in range(clocks):
        v = (int(r.random() < .0005), int(r.random() < .05), int(r.random() < .003), r.choice(lengths))
        dut.rst.value, dut.req.value, dut.drop.value, dut.len.value = v
        await FallingEdge(dut.clk)
        want, was = m.clock(*v), holds
        holds += want
        assert int(dut.hold.value) == want, f"clock {i}: hold {dut.hold.value}, the model says {want}"
        assert int(dut.disagree.value) == 0
    assert holds > clocks // 20


@cocotb.test()
async def short_holds(dut):
    await run(dut, 100_000, [0, 1, 2, 3, 5, 50, 500], 1)


@cocotb.test()
async def past_the_hard_limit(dut):
    await run(dut, 150_000, [9_999, 10_000, 10_001, 16_383], 2)
