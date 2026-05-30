import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer, FallingEdge, ClockCycles


class SchedulerBench:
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


@cocotb.test()
async def test_rc_policer_basic(dut):
    bench = SchedulerBench(dut)
    await bench.init()

    dut._log.info("RC policer basic test - BAG enforcement")


@cocotb.test()
async def test_integration_cycle_counter(dut):
    bench = SchedulerBench(dut)
    await bench.init()

    dut._log.info("Integration cycle counter test")
