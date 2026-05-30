import tte_defs::*;

module integration_cycle_counter #(
    parameter CYCLE_WIDTH = INTEGRATION_CYCLE_WIDTH
) (
    input  wire                    clk_200m,
    input  wire                    rst_n,

    input  wire [31:0]             integration_period_ns,
    input  wire [15:0]             cluster_cycle_len,
    input  wire                    sync_stable,

    input  wire [LOCAL_CLOCK_WIDTH-1:0] local_clock,
    input  wire                    pcf_cycle_update,
    input  wire [15:0]             pcf_cycle_value,

    output reg  [15:0]             current_cycle,
    output reg                     cycle_tick
);

    reg [63:0] last_tick_time;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            current_cycle   <= 16'd0;
            cycle_tick      <= 1'b0;
            last_tick_time  <= 64'd0;
        end else begin
            cycle_tick <= 1'b0;

            if (pcf_cycle_update) begin
                current_cycle <= pcf_cycle_value;
                last_tick_time <= local_clock;
            end else if (sync_stable &&
                       (local_clock - last_tick_time) >= integration_period_ns) begin
                last_tick_time <= last_tick_time + integration_period_ns;
                if (current_cycle >= cluster_cycle_len - 16'd1) begin
                    current_cycle <= 16'd0;
                end else begin
                    current_cycle <= current_cycle + 16'd1;
                end
                cycle_tick <= 1'b1;
            end
        end
    end

endmodule
