import tte_defs::*;

module rc_policer #(
    parameter CLK_FREQ   = CLK_FREQ_200M,
    parameter NUM_VL     = MAX_VL_COUNT
) (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [15:0] vl_id,
    input  wire [15:0] frame_length,
    input  wire        frame_valid,

    input  wire [31:0] bag_ns,
    input  wire [31:0] max_jitter_ns,
    input  wire [15:0] max_frame_size,

    output reg         frame_pass,
    output reg         frame_drop
);

    reg [63:0] last_tx_time [0:NUM_VL-1];
    reg [63:0] local_time;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            frame_pass <= 1'b0;
            frame_drop <= 1'b0;
            local_time <= 64'd0;
            for (integer i = 0; i < NUM_VL; i = i + 1) begin
                last_tx_time[i] <= 64'd0;
            end
        end else begin
            local_time <= local_time + NS_PER_TICK_200M;
            frame_pass <= 1'b0;
            frame_drop <= 1'b0;

            if (frame_valid) begin
                if (frame_length > max_frame_size) begin
                    frame_pass <= 1'b0;
                    frame_drop <= 1'b1;
                end else if (vl_id < NUM_VL &&
                           (local_time - last_tx_time[vl_id]) >= bag_ns) begin
                    frame_pass <= 1'b1;
                    frame_drop <= 1'b0;
                    last_tx_time[vl_id] <= local_time;
                end else begin
                    frame_pass <= 1'b0;
                    frame_drop <= 1'b1;
                end
            end
        end
    end

endmodule
