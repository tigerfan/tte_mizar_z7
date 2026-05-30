import tte_defs::*;

module rgmii_rx (
    input  wire        clk_125m,
    input  wire        rst_n,

    input  wire        rgmii_rx_clk,
    input  wire [3:0]  rgmii_rxd,
    input  wire        rgmii_rx_ctl,

    output reg  [7:0]  rx_data,
    output reg         rx_valid,
    output reg         rx_last,
    output reg         rx_error
);

    reg [3:0] rxd_rise;
    reg [3:0] rxd_fall;
    reg       ctl_rise;
    reg       ctl_fall;
    reg       prev_ctl_rise;

    always @(posedge clk_125m or negedge rst_n) begin
        if (!rst_n) begin
            rxd_rise     <= 4'd0;
            rxd_fall     <= 4'd0;
            ctl_rise     <= 1'b0;
            ctl_fall     <= 1'b0;
            prev_ctl_rise <= 1'b0;
            rx_data      <= 8'd0;
            rx_valid     <= 1'b0;
            rx_last      <= 1'b0;
            rx_error     <= 1'b0;
        end else begin
            rxd_rise <= rgmii_rxd;
            ctl_rise <= rgmii_rx_ctl;

            rxd_fall <= rxd_rise;
            ctl_fall <= ctl_rise;

            rx_valid <= 1'b0;
            rx_last  <= 1'b0;
            rx_error <= 1'b0;

            if (ctl_rise && !prev_ctl_rise) begin
                rx_data  <= {rxd_fall, rxd_rise};
                rx_valid <= 1'b1;
            end else if (ctl_rise && prev_ctl_rise) begin
                rx_data  <= {rxd_fall, rxd_rise};
                rx_valid <= 1'b1;
            end else if (!ctl_rise && prev_ctl_rise) begin
                rx_data  <= {rxd_fall, rxd_rise};
                rx_valid <= 1'b1;
                rx_last  <= 1'b1;
            end

            if (ctl_rise && ctl_fall && (ctl_rise != ctl_fall)) begin
                rx_error <= 1'b1;
            end

            prev_ctl_rise <= ctl_rise;
        end
    end

endmodule
