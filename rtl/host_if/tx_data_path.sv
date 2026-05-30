import tte_defs::*;

module tx_data_path (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [7:0]  ps_tx_data,
    input  wire        ps_tx_valid,
    input  wire        ps_tx_last,
    input  wire [1:0]  ps_tx_frame_type,
    input  wire [15:0] ps_tx_vl_id,
    output wire        ps_tx_ready,

    output reg  [7:0]  mac_tx_data,
    output reg         mac_tx_valid,
    output reg         mac_tx_last,
    input  wire        mac_tx_ready,

    input  wire [15:0] current_integration_cycle,
    input  wire [LOCAL_CLOCK_WIDTH-1:0] local_clock,
    input  wire        sync_stable
);

    assign ps_tx_ready = mac_tx_ready;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            mac_tx_data  <= 8'd0;
            mac_tx_valid <= 1'b0;
            mac_tx_last  <= 1'b0;
        end else begin
            mac_tx_data  <= ps_tx_data;
            mac_tx_valid <= ps_tx_valid;
            mac_tx_last  <= ps_tx_last;
        end
    end

endmodule
