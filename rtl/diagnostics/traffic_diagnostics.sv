import tte_defs::*;

module traffic_diagnostics (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire        tt_tx_event,
    input  wire        tt_rx_event,
    input  wire        rc_tx_event,
    input  wire        rc_rx_event,
    input  wire        be_tx_event,
    input  wire        be_rx_event,
    input  wire        tt_error,
    input  wire        rc_error,

    output reg  [31:0] tt_tx_count,
    output reg  [31:0] tt_rx_count,
    output reg  [31:0] rc_tx_count,
    output reg  [31:0] rc_rx_count,
    output reg  [31:0] be_tx_count,
    output reg  [31:0] be_rx_count,
    output reg  [31:0] tt_error_count,
    output reg  [31:0] rc_error_count
);

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            tt_tx_count   <= 32'd0;
            tt_rx_count   <= 32'd0;
            rc_tx_count   <= 32'd0;
            rc_rx_count   <= 32'd0;
            be_tx_count   <= 32'd0;
            be_rx_count   <= 32'd0;
            tt_error_count <= 32'd0;
            rc_error_count <= 32'd0;
        end else begin
            if (tt_tx_event)  tt_tx_count <= tt_tx_count + 32'd1;
            if (tt_rx_event)  tt_rx_count <= tt_rx_count + 32'd1;
            if (rc_tx_event)  rc_tx_count <= rc_tx_count + 32'd1;
            if (rc_rx_event)  rc_rx_count <= rc_rx_count + 32'd1;
            if (be_tx_event)  be_tx_count <= be_tx_count + 32'd1;
            if (be_rx_event)  be_rx_count <= be_rx_count + 32'd1;
            if (tt_error)     tt_error_count <= tt_error_count + 32'd1;
            if (rc_error)     rc_error_count <= rc_error_count + 32'd1;
        end
    end

endmodule
