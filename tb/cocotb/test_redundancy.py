import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer, ClockCycles


class RedundancyBench:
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
async def test_tt_first_valid_strategy(dut):
    bench = RedundancyBench(dut)
    await bench.init()

    dut._log.info("TT redundancy - first valid strategy test")


@cocotb.test()
async def test_rc_sequence_dedup(dut):
    bench = RedundancyBench(dut)
    await bench.init()

    dut._log.info("RC redundancy - sequence number deduplication test")


@cocotb.test()
async def test_channel_failover(dut):
    bench = RedundancyBench(dut)
    await bench.init()

    dut._log.info("Channel failover test")
