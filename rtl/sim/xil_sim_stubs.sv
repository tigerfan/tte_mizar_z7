module BUFG (
    input  wire I,
    output wire O
);
    assign O = I;
endmodule

module MMCME2_BASE #(
    parameter CLKIN1_PERIOD    = 0.0,
    parameter CLKFBOUT_MULT_F  = 5.0,
    parameter CLKOUT0_DIVIDE_F = 1.0,
    parameter CLKOUT1_DIVIDE   = 1,
    parameter CLKOUT2_DIVIDE   = 1,
    parameter CLKOUT3_DIVIDE   = 1,
    parameter CLKOUT4_DIVIDE   = 1,
    parameter CLKOUT5_DIVIDE   = 1,
    parameter CLKOUT6_DIVIDE   = 1,
    parameter DIVCLK_DIVIDE    = 1
) (
    input  wire CLKIN1,
    input  wire CLKFBIN,
    output wire CLKFBOUT,
    output wire CLKOUT0,
    output wire CLKOUT1,
    output wire CLKOUT2,
    output wire CLKOUT3,
    output wire CLKOUT4,
    output wire CLKOUT5,
    output wire CLKOUT6,
    output wire LOCKED,
    input  wire PWRDWN,
    input  wire RST
);

    real period_ns;
    real clk0_period, clk1_period, clk2_period, clk3_period;

    assign period_ns = CLKIN1_PERIOD * DIVCLK_DIVIDE / CLKFBOUT_MULT_F;
    assign clk0_period = period_ns * CLKOUT0_DIVIDE_F;
    assign clk1_period = period_ns * CLKOUT1_DIVIDE;
    assign clk2_period = period_ns * CLKOUT2_DIVIDE;
    assign clk3_period = period_ns * CLKOUT3_DIVIDE;

    reg clk0_reg = 0;
    reg clk1_reg = 0;
    reg clk2_reg = 0;
    reg clk3_reg = 0;
    reg locked_reg = 0;

    initial begin
        #100;
        locked_reg = 1;
    end

    always begin
        #(clk0_period/2) clk0_reg = ~clk0_reg;
    end

    always begin
        #(clk1_period/2) clk1_reg = ~clk1_reg;
    end

    always begin
        #(clk2_period/2) clk2_reg = ~clk2_reg;
    end

    always begin
        #(clk3_period/2) clk3_reg = ~clk3_reg;
    end

    assign CLKOUT0  = clk0_reg;
    assign CLKOUT1  = clk1_reg;
    assign CLKOUT2  = clk2_reg;
    assign CLKOUT3  = clk3_reg;
    assign CLKOUT4  = 1'b0;
    assign CLKOUT5  = 1'b0;
    assign CLKOUT6  = 1'b0;
    assign CLKFBOUT = clk0_reg;
    assign LOCKED   = locked_reg;

endmodule
