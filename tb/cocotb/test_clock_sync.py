import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer, FallingEdge, ClockCycles
from cocotb.result import TestFailure


class TTEBench:
    def __init__(self, dut):
        self.dut = dut
        self.clk_period_ns = 5

    async def init(self):
        c = Clock(self.dut.clk_200m, self.clk_period_ns, units="ns")
        cocotb.start_soon(c.start(start_high=False))
        self.dut.rst_n.value = 0
        await ClockCycles(self.dut.clk_200m, 10)
        self.dut.rst_n.value = 1
        await ClockCycles(self.dut.clk_200m, 10)

    async def set_sync_role(self, role):
        self.dut.sync_role.value = role

    async def wait_cycles(self, n):
        await ClockCycles(self.dut.clk_200m, n)

    async def get_sync_state(self):
        return int(self.dut.sync_state_out.value)


@cocotb.test()
async def test_sm_state_transition(dut):
    bench = TTEBench(dut)
    await bench.init()

    await bench.set_sync_role(0b01)
    await bench.wait_cycles(5)

    state = await bench.get_sync_state()
    assert state != 0, "SM should not be in OFF state after role set"

    dut._log.info(f"SM initial state: {state}")


@cocotb.test()
async def test_sc_state_transition(dut):
    bench = TTEBench(dut)
    await bench.init()

    await bench.set_sync_role(0b11)
    await bench.wait_cycles(5)

    state = await bench.get_sync_state()
    dut._log.info(f"SC initial state: {state}")


@cocotb.test()
async def test_local_clock_running(dut):
    bench = TTEBench(dut)
    await bench.init()

    await bench.set_sync_role(0b01)
    await bench.wait_cycles(100)

    clock_val = int(dut.local_clock.value)
    assert clock_val > 0, "Local clock should be incrementing"

    await bench.wait_cycles(100)
    clock_val2 = int(dut.local_clock.value)
    assert clock_val2 > clock_val, "Local clock should keep incrementing"

    dut._log.info(f"Clock values: {clock_val} -> {clock_val2}, diff={clock_val2-clock_val}")


@cocotb.test()
async def test_role_config(dut):
    bench = TTEBench(dut)
    await bench.init()

    for role, name in [(0b01, "SM"), (0b10, "CM"), (0b11, "SC")]:
        await bench.set_sync_role(role)
        await bench.wait_cycles(5)

        sm_en = int(dut.enable_sm.value)
        cm_en = int(dut.enable_cm.value)
        sc_en = int(dut.enable_sc.value)

        if role == 0b01:
            assert sm_en == 1 and cm_en == 0 and sc_en == 0
        elif role == 0b10:
            assert sm_en == 0 and cm_en == 1 and sc_en == 0
        elif role == 0b11:
            assert sm_en == 0 and cm_en == 0 and sc_en == 1

        dut._log.info(f"Role {name}: SM={sm_en} CM={cm_en} SC={sc_en}")
