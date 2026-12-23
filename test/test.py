import os
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import ClockCycles, Timer

GATES = os.environ.get("GATES") == "yes"   # the gate-level run has no delays, so the ring cannot be started there


async def spi(dut, write, addr, data=0):
    base = int(dut.ui_in.value) & 0x1F
    frame = write << 15 | addr << 8 | data
    got = 0
    dut.ui_in.value = base
    await Timer(200, "ns")
    for i in range(15, -1, -1):
        mosi = (frame >> i & 1) << 6
        dut.ui_in.value = base | mosi
        await Timer(100, "ns")
        dut.ui_in.value = base | mosi | 0x20
        await Timer(50, "ns")
        got = got << 1 | int(dut.uo_out.value) >> 6 & 1
        await Timer(50, "ns")
        dut.ui_in.value = base | mosi
    await Timer(200, "ns")
    dut.ui_in.value = base | 0x80
    await Timer(200, "ns")
    return got & 0xFF


async def start(dut):
    cocotb.start_soon(Clock(dut.clk, 20, "ns").start())
    dut.ena.value = 1
    dut.ui_in.value = 0x80
    dut.uio_in.value = 0
    dut.rst_n.value = 0
    await ClockCycles(dut.clk, 10)
    dut.rst_n.value = 1
    await ClockCycles(dut.clk, 30)


@cocotb.test()
async def registers(dut):
    await start(dut)
    assert await spi(dut, 0, 8) == 0x48
    for addr, value in ((1, 0xA5), (2, 0x02), (3, 0x32), (4, 0x15), (5, 0xC8), (6, 0x01)):
        await spi(dut, 1, addr, value)
        assert await spi(dut, 0, addr) == value
    assert int(dut.uo_out.value) & 1 == 0


@cocotb.test(skip=GATES)
async def pair_raises_one_hold(dut):
    await start(dut)
    for addr, value in ((3, 50), (4, 0), (5, 200), (0, 1)):   # 50-clock hold, deadline 200 clocks, holds on
        await spi(dut, 1, addr, value)
    dut.ui_in.value = 0x88                                    # arm
    await ClockCycles(dut.clk, 4)
    dut.ui_in.value = 0x8C                                    # round mark
    await ClockCycles(dut.clk, 3)
    dut.ui_in.value = 0x89
    await Timer(3, "ns")
    dut.ui_in.value = 0x8B
    high = 0
    for _ in range(150):
        await ClockCycles(dut.clk, 1)
        high += int(dut.uo_out.value) & 1
    assert high == 50, high
