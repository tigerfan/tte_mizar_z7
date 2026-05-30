import tte_defs::*;

module mmcm_wrapper (
    input  wire        clk_50m,
    input  wire        rst_n,

    output wire        clk_200m,
    output wire        clk_125m,
    output wire        clk_50m_out,
    output wire        clk_25m,
    output wire        locked
);

    wire        clk_fb;
    wire        clk_200m_raw;
    wire        clk_125m_raw;
    wire        clk_50m_raw;
    wire        clk_25m_raw;

    BUFG u_bufg_200m (.I(clk_200m_raw), .O(clk_200m));
    BUFG u_bufg_125m (.I(clk_125m_raw), .O(clk_125m));
    BUFG u_bufg_50m  (.I(clk_50m_raw),  .O(clk_50m_out));
    BUFG u_bufg_25m  (.I(clk_25m_raw),  .O(clk_25m));

    MMCME2_BASE #(
        .CLKIN1_PERIOD    (20.0),
        .CLKFBOUT_MULT_F  (20.000),
        .CLKOUT0_DIVIDE_F (5.000),
        .CLKOUT1_DIVIDE   (8),
        .CLKOUT2_DIVIDE   (20),
        .CLKOUT3_DIVIDE   (40),
        .CLKOUT4_DIVIDE   (1),
        .CLKOUT5_DIVIDE   (1),
        .CLKOUT6_DIVIDE   (1),
        .DIVCLK_DIVIDE    (1)
    ) u_mmcm (
        .CLKIN1   (clk_50m),
        .CLKFBIN  (clk_fb),
        .CLKFBOUT (clk_fb),
        .CLKOUT0  (clk_200m_raw),
        .CLKOUT1  (clk_125m_raw),
        .CLKOUT2  (clk_50m_raw),
        .CLKOUT3  (clk_25m_raw),
        .CLKOUT4  (),
        .CLKOUT5  (),
        .CLKOUT6  (),
        .LOCKED   (locked),
        .PWRDWN   (1'b0),
        .RST      (!rst_n)
    );

endmodule
