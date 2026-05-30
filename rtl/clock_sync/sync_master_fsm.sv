import tte_defs::*;

module sync_master_fsm #(
    parameter CLOCK_WIDTH = LOCAL_CLOCK_WIDTH
) (
    input  wire                    clk_200m,
    input  wire                    rst_n,

    input  wire [1:0]              sync_role,
    input  wire [7:0]              sync_domain,
    input  wire [7:0]              sync_priority,
    input  wire [31:0]             integration_period_ns,
    input  wire [15:0]             cluster_cycle_len,

    input  wire [CLOCK_WIDTH-1:0]  local_clock,
    input  wire [15:0]             current_integration_cycle,

    output reg                     pcf_send_req,
    output reg  [2:0]              pcf_type_out,
    output reg  [7:0]              pcf_domain_out,
    output reg  [7:0]              pcf_priority_out,
    output reg  [CLOCK_WIDTH-1:0]  pcf_membership_new_out,
    output reg  [15:0]             pcf_cycle_out,

    input  wire                    pcf_send_done,
    input  wire                    sync_loss_event,

    output reg  [3:0]              sync_state,
    output reg                     sync_state_valid
);

    localparam INTEGRATE_COUNT_MAX = 4'd3;
    localparam STABLE_COUNT_MAX   = 4'd2;

    reg [3:0]  integrate_count;
    reg [3:0]  stable_count;
    reg [63:0] last_pcf_send_time;
    reg        cold_start_done;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            sync_state        <= SYNC_STATE_OFF;
            sync_state_valid  <= 1'b0;
            pcf_send_req      <= 1'b0;
            pcf_type_out      <= PCF_TYPE_INTEGRATE;
            integrate_count   <= 4'd0;
            stable_count      <= 4'd0;
            last_pcf_send_time <= 64'd0;
            cold_start_done   <= 1'b0;
        end else begin
            pcf_send_req <= 1'b0;
            sync_state_valid <= 1'b1;

            if (sync_role != SYNC_ROLE_SM) begin
                sync_state <= SYNC_STATE_OFF;
                sync_state_valid <= 1'b0;
            end else begin
                case (sync_state)
                    SYNC_STATE_OFF: begin
                        sync_state <= SYNC_STATE_INIT;
                        integrate_count <= 4'd0;
                        cold_start_done <= 1'b0;
                    end

                    SYNC_STATE_INIT: begin
                        if (!cold_start_done) begin
                            pcf_send_req  <= 1'b1;
                            pcf_type_out  <= PCF_TYPE_COLD_START;
                            pcf_domain_out <= sync_domain;
                            pcf_priority_out <= sync_priority;
                            pcf_cycle_out <= current_integration_cycle;
                            cold_start_done <= 1'b1;
                            last_pcf_send_time <= local_clock;
                            sync_state <= SYNC_STATE_INTEGRATE;
                            integrate_count <= 4'd1;
                        end
                    end

                    SYNC_STATE_INTEGRATE: begin
                        if (local_clock - last_pcf_send_time >= integration_period_ns) begin
                            pcf_send_req  <= 1'b1;
                            pcf_type_out  <= PCF_TYPE_INTEGRATE;
                            pcf_domain_out <= sync_domain;
                            pcf_priority_out <= sync_priority;
                            pcf_cycle_out <= current_integration_cycle;
                            last_pcf_send_time <= local_clock;
                            integrate_count <= integrate_count + 4'd1;

                            if (integrate_count >= INTEGRATE_COUNT_MAX) begin
                                sync_state <= SYNC_STATE_TENTATIVE;
                                integrate_count <= 4'd0;
                            end
                        end

                        if (sync_loss_event) begin
                            sync_state <= SYNC_STATE_INIT;
                            integrate_count <= 4'd0;
                            cold_start_done <= 1'b0;
                        end
                    end

                    SYNC_STATE_TENTATIVE: begin
                        if (local_clock - last_pcf_send_time >= integration_period_ns) begin
                            pcf_send_req  <= 1'b1;
                            pcf_type_out  <= PCF_TYPE_INTEGRATE;
                            pcf_domain_out <= sync_domain;
                            pcf_priority_out <= sync_priority;
                            pcf_cycle_out <= current_integration_cycle;
                            last_pcf_send_time <= local_clock;
                            stable_count <= stable_count + 4'd1;

                            if (stable_count >= STABLE_COUNT_MAX) begin
                                sync_state <= SYNC_STATE_STABLE;
                                stable_count <= 4'd0;
                            end
                        end

                        if (sync_loss_event) begin
                            sync_state <= SYNC_STATE_INTEGRATE;
                            integrate_count <= 4'd0;
                            stable_count <= 4'd0;
                        end
                    end

                    SYNC_STATE_STABLE: begin
                        if (local_clock - last_pcf_send_time >= integration_period_ns) begin
                            pcf_send_req  <= 1'b1;
                            pcf_type_out  <= PCF_TYPE_INTEGRATE;
                            pcf_domain_out <= sync_domain;
                            pcf_priority_out <= sync_priority;
                            pcf_cycle_out <= current_integration_cycle;
                            last_pcf_send_time <= local_clock;
                        end

                        if (sync_loss_event) begin
                            sync_state <= SYNC_STATE_INTEGRATE;
                            integrate_count <= 4'd0;
                            stable_count <= 4'd0;
                        end
                    end

                    default: sync_state <= SYNC_STATE_OFF;
                endcase
            end
        end
    end

endmodule
