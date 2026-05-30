import tte_defs::*;

module tt_scheduler #(
    parameter MAX_ENTRIES  = 256,
    parameter ENTRY_WIDTH  = 64
) (
    input  wire                clk_200m,
    input  wire                rst_n,

    input  wire [15:0]         current_integration_cycle,
    input  wire [LOCAL_CLOCK_WIDTH-1:0] local_clock,

    input  wire [ENTRY_WIDTH-1:0] sched_entry_rd_data,
    output reg  [15:0]         sched_entry_addr,

    output reg  [15:0]         trigger_vl_id,
    output reg                 trigger_valid,
    output reg  [3:0]          trigger_channel_mask,

    input  wire                tx_complete
);

    reg [15:0] entry_idx;
    reg [15:0] entry_count;
    reg        scanning;
    reg        waiting_tx;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            entry_idx        <= 16'd0;
            entry_count      <= 16'd0;
            scanning         <= 1'b0;
            waiting_tx       <= 1'b0;
            trigger_valid    <= 1'b0;
            trigger_vl_id    <= 16'd0;
            trigger_channel_mask <= 4'd0;
            sched_entry_addr <= 16'd0;
        end else begin
            trigger_valid <= 1'b0;

            if (waiting_tx) begin
                if (tx_complete) begin
                    waiting_tx <= 1'b0;
                end
            end else if (!scanning) begin
                entry_idx <= 16'd0;
                scanning  <= 1'b1;
            end else if (entry_idx < entry_count) begin
                sched_entry_addr <= entry_idx;

                if (sched_entry_rd_data[63:48] == current_integration_cycle &&
                    sched_entry_rd_data[47:16] <= local_clock[31:0]) begin
                    trigger_vl_id <= sched_entry_rd_data[31:16];
                    trigger_channel_mask <= sched_entry_rd_data[15:12];
                    trigger_valid <= 1'b1;
                    waiting_tx <= 1'b1;
                    entry_idx <= entry_idx + 16'd1;
                end else begin
                    entry_idx <= entry_idx + 16'd1;
                end
            end else begin
                scanning <= 1'b0;
            end
        end
    end

endmodule
