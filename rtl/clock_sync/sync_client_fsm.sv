import tte_defs::*;

module sync_client_fsm #(
    parameter CLOCK_WIDTH = LOCAL_CLOCK_WIDTH
) (
    input  wire                    clk_200m,
    input  wire                    rst_n,

    input  wire [1:0]              sync_role,
    input  wire [7:0]              sync_domain,
    input  wire [31:0]             precision_window_ns,

    input  wire                    pcf_rx_valid,
    input  wire [2:0]              pcf_rx_type,
    input  wire [7:0]              pcf_rx_domain,
    input  wire [CLOCK_WIDTH-1:0]  pcf_rx_clock_value,
    input  wire [CLOCK_WIDTH-1:0]  pcf_rx_membership_new,
    input  wire [15:0]             pcf_rx_cycle,

    input  wire [CLOCK_WIDTH-1:0]  local_clock,
    input  wire [CLOCK_WIDTH-1:0]  permanence_point,

    output reg  [CLOCK_WIDTH-1:0]  clock_correction,
    output reg                     correction_valid,
    output reg  [15:0]             current_integration_cycle,
    output reg  [3:0]              sync_state,
    output reg                     sync_state_valid
);

    reg [3:0]  integrate_count;
    reg [3:0]  stable_count;
    reg [63:0] last_pcf_receive_time;
    reg [15:0] expected_cycle;

    localparam INTEGRATE_THRESHOLD = 4'd3;
    localparam STABLE_THRESHOLD    = 4'd2;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            sync_state            <= SYNC_STATE_OFF;
            sync_state_valid      <= 1'b0;
            clock_correction      <= {CLOCK_WIDTH{1'b0}};
            correction_valid      <= 1'b0;
            current_integration_cycle <= 16'd0;
            integrate_count       <= 4'd0;
            stable_count          <= 4'd0;
            last_pcf_receive_time <= 64'd0;
            expected_cycle        <= 16'd0;
        end else begin
            correction_valid <= 1'b0;
            sync_state_valid <= 1'b1;

            if (sync_role != SYNC_ROLE_SC) begin
                sync_state <= SYNC_STATE_OFF;
                sync_state_valid <= 1'b0;
            end else begin
                if (pcf_rx_valid && pcf_rx_domain == sync_domain) begin
                    last_pcf_receive_time <= local_clock;

                    case (pcf_rx_type)
                        PCF_TYPE_COLD_START, PCF_TYPE_COLD_START_P: begin
                            current_integration_cycle <= 16'd0;
                            expected_cycle <= 16'd1;
                            integrate_count <= 4'd1;
                            sync_state <= SYNC_STATE_INTEGRATE;
                        end

                        PCF_TYPE_INTEGRATE, PCF_TYPE_INTEGRATE_P: begin
                            if (pcf_rx_cycle == expected_cycle) begin
                                current_integration_cycle <= pcf_rx_cycle;
                                expected_cycle <= pcf_rx_cycle + 16'd1;

                                clock_correction <= pcf_rx_clock_value - local_clock;
                                correction_valid <= 1'b1;

                                case (sync_state)
                                    SYNC_STATE_OFF, SYNC_STATE_INIT: begin
                                        sync_state <= SYNC_STATE_INTEGRATE;
                                        integrate_count <= 4'd1;
                                    end

                                    SYNC_STATE_INTEGRATE: begin
                                        integrate_count <= integrate_count + 4'd1;
                                        if (integrate_count >= INTEGRATE_THRESHOLD) begin
                                            sync_state <= SYNC_STATE_TENTATIVE;
                                            integrate_count <= 4'd0;
                                            stable_count <= 4'd0;
                                        end
                                    end

                                    SYNC_STATE_TENTATIVE: begin
                                        stable_count <= stable_count + 4'd1;
                                        if (stable_count >= STABLE_THRESHOLD) begin
                                            sync_state <= SYNC_STATE_STABLE;
                                            stable_count <= 4'd0;
                                        end
                                    end

                                    SYNC_STATE_STABLE: begin
                                        stable_count <= 4'd0;
                                    end
                                endcase
                            end
                        end

                        default: ;
                    endcase
                end

                if (sync_state == SYNC_STATE_OFF) begin
                    sync_state <= SYNC_STATE_INIT;
                end
            end
        end
    end

endmodule
