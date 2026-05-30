import tte_defs::*;

module be_handler (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire        tt_active,
    input  wire        rc_active,

    input  wire [7:0]  tx_data,
    input  wire        tx_valid,
    input  wire        tx_last,
    output wire        tx_ready,

    output reg  [7:0]  rx_data,
    output reg         rx_valid,
    output reg         rx_last,
    input  wire        rx_ready
);

    assign tx_ready = !tt_active && !rc_active;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            rx_valid <= 1'b0;
            rx_last  <= 1'b0;
            rx_data  <= 8'd0;
        end else begin
            rx_valid <= 1'b0;
            rx_last  <= 1'b0;

            if (!tt_active && !rc_active && rx_ready) begin
                rx_valid <= tx_valid;
                rx_data  <= tx_data;
                rx_last  <= tx_last;
            end
        end
    end

endmodule
