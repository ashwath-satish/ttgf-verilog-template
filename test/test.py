# SPDX-License-Identifier: Apache-2.0
import cocotb
from cocotb.triggers import Timer

BITS_PER_ROW = 10
MULTIPLIER_BITS = 4
MAC_CYCLES = BITS_PER_ROW * MULTIPLIER_BITS


async def tick(dut, count=1):
    for _ in range(count):
        dut.clk.value = 0
        await Timer(500, unit="ns")
        dut.clk.value = 1
        await Timer(500, unit="ns")


def outputs(dut):
    pins = int(dut.uio_out.value)
    result = int(dut.uo_out.value) | (((pins >> 2) & 3) << 8)
    return result, bool(pins & 16), bool(pins & 32)


async def reset(dut):
    dut.clk.value = 0
    dut.ena.value = 1
    dut.rst_n.value = 0
    dut.ui_in.value = 0
    dut.uio_in.value = 0
    await tick(dut)
    dut.rst_n.value = 1
    assert outputs(dut) == (0, False, False)
    assert int(dut.uio_oe.value) == 0x3c


async def start(dut, a, b):
    dut.ui_in.value = (b << 4) | a
    dut.uio_in.value = 1
    await tick(dut)
    dut.uio_in.value = 0


async def mac(dut, a, b, previous):
    await start(dut, a, b)
    assert outputs(dut) == (previous, True, False)
    dut.ui_in.value = 0
    await tick(dut, MAC_CYCLES - 1)
    assert outputs(dut) == (previous, True, False)
    await tick(dut)
    expected = (previous + a * b) % 1024
    assert outputs(dut) == (expected, False, True), (a, b, previous, outputs(dut))
    return expected


@cocotb.test()
async def operand_pairs(dut):
    await reset(dut)
    total = 0
    for a in range(16):
        for b in range(16):
            total = await mac(dut, a, b, total)


@cocotb.test()
async def controls(dut):
    await reset(dut)
    await mac(dut, 3, 2, 0)
    await mac(dut, 2, 2, 6)
    await start(dut, 15, 15)
    await tick(dut, 5)
    dut.ena.value = 0
    await tick(dut, 12)
    dut.ena.value = 1
    dut.ui_in.value = 0
    dut.uio_in.value = 1
    await tick(dut, MAC_CYCLES - 6)
    assert outputs(dut) == (10, True, False)
    await tick(dut, 4)
    assert outputs(dut) == (235, False, True)
    dut.uio_in.value = 0
    await tick(dut)
    await start(dut, 1, 1)
    await tick(dut, 3)
    dut.uio_in.value = 2
    await tick(dut)
    assert outputs(dut) == (0, False, False)
    dut.uio_in.value = 0
    await mac(dut, 5, 7, 0)
    await start(dut, 8, 8)
    await reset(dut)
    await tick(dut, MAC_CYCLES + 1)
    assert outputs(dut) == (0, False, False)
