import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer, ClockCycles


class ConvergenceBench:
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
async def test_convergence_odd_count(dut):
    bench = ConvergenceBench(dut)
    await bench.init()

    dut._log.info("Convergence function test - odd SM count")


@cocotb.test()
async def test_convergence_even_count(dut):
    bench = ConvergenceBench(dut)
    await bench.init()

    dut._log.info("Convergence function test - even SM count")


@cocotb.test()
async def test_convergence_fault_tolerance(dut):
    bench = ConvergenceBench(dut)
    await bench.init()

    dut._log.info("Convergence function test - fault tolerance")
