import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer, ClockCycles


class TTETopBench:
    def __init__(self, dut):
        self.dut = dut
        self.clk_period_ns = 20

    async def init(self):
        c = Clock(self.dut.PL_CLK_50M, self.clk_period_ns, units="ns")
        cocotb.start_soon(c.start(start_high=False))
        self.dut.rst_n_raw.value = 0
        await ClockCycles(self.dut.PL_CLK_50M, 20)
        self.dut.rst_n_raw.value = 1
        await ClockCycles(self.dut.PL_CLK_50M, 100)


@cocotb.test()
async def test_top_reset(dut):
    bench = TTETopBench(dut)
    await bench.init()

    dut._log.info("Top-level reset test completed")


@cocotb.test()
async def test_top_clock_generation(dut):
    bench = TTETopBench(dut)
    await bench.init()

    locked = int(dut.mmcm_locked.value) if hasattr(dut, 'mmcm_locked') else 1
    dut._log.info(f"MMCM locked: {locked}")


@cocotb.test()
async def test_top_led_status(dut):
    bench = TTETopBench(dut)
    await bench.init()

    led_sync = int(dut.led_sync.value) if hasattr(dut, 'led_sync') else 0
    led_ch0 = int(dut.led_ch0_link.value) if hasattr(dut, 'led_ch0_link') else 0
    dut._log.info(f"LED status: sync={led_sync}, ch0={led_ch0}")
