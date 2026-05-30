import tte_defs::*;

module rgmii_tx (
    input  wire        clk_125m,
    input  wire        rst_n,

    input  wire [7:0]  tx_data,
    input  wire        tx_valid,
    input  wire        tx_last,
    output wire        tx_ready,

    output wire        rgmii_tx_clk,
    output wire [3:0]  rgmii_txd,
    output wire        rgmii_tx_ctl
);

    assign tx_ready = 1'b1;

    reg [3:0] txd_rise;
    reg [3:0] txd_fall;
    reg       ctl_rise;
    reg       ctl_fall;
    reg       tx_clk_reg;

    always @(posedge clk_125m or negedge rst_n) begin
        if (!rst_n) begin
            txd_rise   <= 4'd0;
            txd_fall   <= 4'd0;
            ctl_rise   <= 1'b0;
            ctl_fall   <= 1'b0;
            tx_clk_reg <= 1'b0;
        end else begin
            tx_clk_reg <= ~tx_clk_reg;

            if (tx_valid) begin
                txd_rise <= tx_data[3:0];
                txd_fall <= tx_data[7:4];
                ctl_rise <= 1'b1;
                ctl_fall <= tx_last ? 1'b0 : 1'b1;
            end else begin
                txd_rise <= 4'd0;
                txd_fall <= 4'd0;
                ctl_rise <= 1'b0;
                ctl_fall <= 1'b0;
            end
        end
    end

    assign rgmii_tx_clk = tx_clk_reg;
    assign rgmii_txd    = tx_clk_reg ? txd_fall : txd_rise;
    assign rgmii_tx_ctl = tx_clk_reg ? ctl_fall : ctl_rise;

endmodule
