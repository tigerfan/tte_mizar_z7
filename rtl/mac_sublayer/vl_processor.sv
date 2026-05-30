import tte_defs::*;

module vl_processor #(
    parameter NUM_VL = MAX_VL_COUNT
) (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [15:0] vl_id,
    input  wire [1:0]  frame_type,
    input  wire        frame_valid,

    input  wire [7:0]  rx_data,
    input  wire        rx_valid,
    input  wire        rx_last,

    output reg  [7:0]  tx_data,
    output reg         tx_valid,
    output reg         tx_last,

    output reg         vl_match,
    output reg         vl_drop
);

    reg [15:0] vl_table [0:NUM_VL-1];
    reg        vl_enabled [0:NUM_VL-1];
    reg        vl_checked;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            vl_match   <= 1'b0;
            vl_drop    <= 1'b0;
            vl_checked <= 1'b0;
            tx_valid   <= 1'b0;
            tx_last    <= 1'b0;
            for (integer i = 0; i < NUM_VL; i = i + 1) begin
                vl_table[i]  <= 16'd0;
                vl_enabled[i] <= 1'b0;
            end
        end else begin
            tx_valid <= 1'b0;
            tx_last  <= 1'b0;

            if (frame_valid && !vl_checked) begin
                if (vl_id < NUM_VL && vl_enabled[vl_id] && vl_table[vl_id] == vl_id) begin
                    vl_match <= 1'b1;
                    vl_drop  <= 1'b0;
                end else begin
                    vl_match <= 1'b0;
                    vl_drop  <= 1'b1;
                end
                vl_checked <= 1'b1;
            end

            if (frame_valid && vl_match && rx_valid) begin
                tx_data  <= rx_data;
                tx_valid <= 1'b1;
                tx_last  <= rx_last;
            end

            if (rx_last) begin
                vl_checked <= 1'b0;
                vl_match   <= 1'b0;
                vl_drop    <= 1'b0;
            end
        end
    end

endmodule
