import cocotb
from cocotb.clock import Clock
from cocotb.triggers import RisingEdge, Timer, ClockCycles


class FrameBench:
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

    async def send_frame(self, data_bytes):
        for i, byte in enumerate(data_bytes):
            self.dut.rx_data.value = byte
            self.dut.rx_valid.value = 1
            self.dut.rx_last.value = 1 if i == len(data_bytes) - 1 else 0
            await RisingEdge(self.dut.clk_200m)
        self.dut.rx_valid.value = 0
        self.dut.rx_last.value = 0


@cocotb.test()
async def test_tt_frame_classification(dut):
    bench = FrameBench(dut)
    await bench.init()

    tt_frame = [0x00] * 12 + [0xAB, 0xAD, 0x00, 0x01] + [0xAA] * 46
    await bench.send_frame(tt_frame)

    await ClockCycles(dut.clk_200m, 5)

    frame_type = int(dut.frame_type.value)
    dut._log.info(f"Classified frame type: {frame_type}")

    assert frame_type == 0b00, f"Expected TT frame type (0), got {frame_type}"


@cocotb.test()
async def test_rc_frame_classification(dut):
    bench = FrameBench(dut)
    await bench.init()

    rc_frame = [0x00] * 12 + [0xAB, 0xAE, 0x00, 0x02] + [0xBB] * 46
    await bench.send_frame(rc_frame)

    await ClockCycles(dut.clk_200m, 5)

    frame_type = int(dut.frame_type.value)
    dut._log.info(f"Classified frame type: {frame_type}")

    assert frame_type == 0b01, f"Expected RC frame type (1), got {frame_type}"


@cocotb.test()
async def test_pcf_frame_classification(dut):
    bench = FrameBench(dut)
    await bench.init()

    pcf_frame = [0x00] * 12 + [0x89, 0x1D, 0x00, 0x03] + [0xCC] * 46
    await bench.send_frame(pcf_frame)

    await ClockCycles(dut.clk_200m, 5)

    frame_type = int(dut.frame_type.value)
    dut._log.info(f"Classified frame type: {frame_type}")

    assert frame_type == 0b11, f"Expected PCF frame type (3), got {frame_type}"


@cocotb.test()
async def test_be_frame_classification(dut):
    bench = FrameBench(dut)
    await bench.init()

    be_frame = [0x00] * 12 + [0x08, 0x00, 0x00, 0x00] + [0xDD] * 46
    await bench.send_frame(be_frame)

    await ClockCycles(dut.clk_200m, 5)

    frame_type = int(dut.frame_type.value)
    dut._log.info(f"Classified frame type: {frame_type}")

    assert frame_type == 0b10, f"Expected BE frame type (2), got {frame_type}"
