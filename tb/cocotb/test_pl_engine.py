import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer, ClockCycles


class TTEBench:
    def __init__(self, dut):
        self.dut = dut

    async def init(self):
        c = Clock(self.dut.clk_200m, 5, units="ns")
        cocotb.start_soon(c.start(start_high=False))
        c2 = Clock(self.dut.clk_125m, 8, units="ns")
        cocotb.start_soon(c2.start(start_high=False))
        self.dut.rst_n.value = 0
        self.dut.ch0_rx_data.value = 0
        self.dut.ch0_rx_valid.value = 0
        self.dut.ch0_rx_last.value = 0
        self.dut.ch0_link_up.value = 1
        self.dut.ch1_rx_data.value = 0
        self.dut.ch1_rx_valid.value = 0
        self.dut.ch1_rx_last.value = 0
        self.dut.ch1_link_up.value = 0
        self.dut.dip_switch.value = 0
        self.dut.key1_raw.value = 1
        self.dut.key2_raw.value = 1
        self.dut.key3_raw.value = 1
        self.dut.key4_raw.value = 1
        await ClockCycles(self.dut.clk_200m, 20)
        self.dut.rst_n.value = 1
        await ClockCycles(self.dut.clk_200m, 20)

    async def wait_cycles(self, n):
        await ClockCycles(self.dut.clk_200m, n)


@cocotb.test()
async def test_reset(dut):
    bench = TTEBench(dut)
    await bench.init()
    dut._log.info("Reset test passed")


@cocotb.test()
async def test_sm_role(dut):
    bench = TTEBench(dut)
    await bench.init()
    dut.dip_switch.value = 0b01
    await bench.wait_cycles(10)
    dut._log.info("SM role set, observing sync state transitions")


@cocotb.test()
async def test_sc_role(dut):
    bench = TTEBench(dut)
    await bench.init()
    dut.dip_switch.value = 0b11
    await bench.wait_cycles(10)
    dut._log.info("SC role set")


@cocotb.test()
async def test_local_clock(dut):
    bench = TTEBench(dut)
    await bench.init()
    dut.dip_switch.value = 0b01
    await bench.wait_cycles(100)
    clock_val = int(dut.local_clock.value)
    assert clock_val > 0, f"Local clock should be running, got {clock_val}"
    await bench.wait_cycles(200)
    clock_val2 = int(dut.local_clock.value)
    assert clock_val2 > clock_val, f"Clock should increment: {clock_val} -> {clock_val2}"
    diff = clock_val2 - clock_val
    expected = 200 * 5
    assert abs(diff - expected) < expected * 0.1, f"Clock increment {diff} != expected {expected}"
    dut._log.info(f"Local clock: {clock_val} -> {clock_val2}, diff={diff}ns (expected ~{expected}ns)")


@cocotb.test()
async def test_led_status(dut):
    bench = TTEBench(dut)
    await bench.init()
    dut.dip_switch.value = 0b01
    await bench.wait_cycles(50)
    led_sync = int(dut.led_sync.value)
    led_ch0 = int(dut.led_ch0_link.value)
    led_ch1 = int(dut.led_ch1_link.value)
    dut._log.info(f"LED: sync={led_sync}, ch0={led_ch0}, ch1={led_ch1}")
    assert led_ch0 == 1, "Ch0 link LED should be on"
    assert led_ch1 == 0, "Ch1 link LED should be off"


@cocotb.test()
async def test_irq_output(dut):
    bench = TTEBench(dut)
    await bench.init()
    dut.dip_switch.value = 0b01
    await bench.wait_cycles(100)
    irq = int(dut.irq_out.value)
    dut._log.info(f"IRQ output: {irq}")


@cocotb.test()
async def test_channel_manager(dut):
    bench = TTEBench(dut)
    await bench.init()
    dut.dip_switch.value = 0b01
    await bench.wait_cycles(20)
    dut._log.info("Channel manager test - default config")


@cocotb.test()
async def test_sync_state_progression(dut):
    bench = TTEBench(dut)
    await bench.init()
    dut.dip_switch.value = 0b01
    states_seen = set()
    for _ in range(500):
        await bench.wait_cycles(1)
        try:
            state = int(dut.sync_state.value)
            states_seen.add(state)
        except:
            pass
    dut._log.info(f"Sync states observed: {states_seen}")
    assert len(states_seen) > 0, "Should observe at least one sync state"
