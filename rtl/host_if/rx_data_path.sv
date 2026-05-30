import tte_defs::*;

module rx_data_path (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [7:0]  mac_rx_data,
    input  wire        mac_rx_valid,
    input  wire        mac_rx_last,
    input  wire [1:0]  mac_rx_frame_type,
    input  wire [15:0] mac_rx_vl_id,

    output reg  [7:0]  ps_rx_data,
    output reg         ps_rx_valid,
    output reg         ps_rx_last,
    output reg  [1:0]  ps_rx_frame_type,
    output reg  [15:0] ps_rx_vl_id,
    input  wire        ps_rx_ready
);

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            ps_rx_data       <= 8'd0;
            ps_rx_valid      <= 1'b0;
            ps_rx_last       <= 1'b0;
            ps_rx_frame_type <= 2'b00;
            ps_rx_vl_id      <= 16'd0;
        end else begin
            ps_rx_valid <= 1'b0;

            if (ps_rx_ready || !ps_rx_valid) begin
                ps_rx_data       <= mac_rx_data;
                ps_rx_valid      <= mac_rx_valid;
                ps_rx_last       <= mac_rx_last;
                ps_rx_frame_type <= mac_rx_frame_type;
                ps_rx_vl_id      <= mac_rx_vl_id;
            end
        end
    end

endmodule
