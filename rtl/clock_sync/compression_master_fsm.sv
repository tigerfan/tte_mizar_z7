import tte_defs::*;

module compression_master_fsm #(
    parameter CLOCK_WIDTH = LOCAL_CLOCK_WIDTH,
    parameter MAX_SM      = MAX_SM_COUNT
) (
    input  wire                    clk_200m,
    input  wire                    rst_n,

    input  wire [1:0]              sync_role,
    input  wire [7:0]              sync_domain,
    input  wire [7:0]              sync_priority,
    input  wire [31:0]             integration_period_ns,
    input  wire [31:0]             precision_window_ns,

    input  wire                    pcf_rx_valid,
    input  wire [2:0]              pcf_rx_type,
    input  wire [7:0]              pcf_rx_domain,
    input  wire [7:0]              pcf_rx_priority,
    input  wire [CLOCK_WIDTH-1:0]  pcf_rx_membership,
    input  wire [CLOCK_WIDTH-1:0]  pcf_rx_clock_value,
    input  wire [15:0]             pcf_rx_cycle,

    input  wire [CLOCK_WIDTH-1:0]  local_clock,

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

    reg [CLOCK_WIDTH-1:0] sm_clock_values [0:MAX_SM-1];
    reg [MAX_SM-1:0]      sm_received;
    reg [4:0]             sm_count;
    reg [4:0]             sm_faulty;
    reg [63:0]            collection_start_time;
    reg                   collecting;
    reg [3:0]             integrate_count;

    wire [CLOCK_WIDTH-1:0] compressed_clock;
    wire                   compressed_valid;

    wire [MAX_SM*CLOCK_WIDTH-1:0] sm_clock_values_flat;

    genvar gi;
    for (gi = 0; gi < MAX_SM; gi = gi + 1) begin : gen_pack_sm
        assign sm_clock_values_flat[gi*CLOCK_WIDTH +: CLOCK_WIDTH] = sm_clock_values[gi];
    end

    convergence_function #(
        .MAX_SM(MAX_SM),
        .CLK_WIDTH(CLOCK_WIDTH)
    ) u_convergence (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .sm_clock_values_flat(sm_clock_values_flat),
        .num_valid_sm(sm_count),
        .num_faulty_sm(sm_faulty),
        .compressed_clock(compressed_clock),
        .valid(compressed_valid)
    );

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            sync_state       <= SYNC_STATE_OFF;
            sync_state_valid <= 1'b0;
            pcf_send_req     <= 1'b0;
            collecting       <= 1'b0;
            sm_count         <= 5'd0;
            sm_faulty        <= 5'd0;
            sm_received      <= {MAX_SM{1'b0}};
            integrate_count  <= 4'd0;
            collection_start_time <= 64'd0;
            for (integer i = 0; i < MAX_SM; i = i + 1) begin
                sm_clock_values[i] <= {CLOCK_WIDTH{1'b0}};
            end
        end else begin
            pcf_send_req <= 1'b0;
            sync_state_valid <= 1'b1;

            if (sync_role != SYNC_ROLE_CM) begin
                sync_state <= SYNC_STATE_OFF;
                sync_state_valid <= 1'b0;
            end else begin
                if (pcf_rx_valid && pcf_rx_domain == sync_domain) begin
                    if (!collecting) begin
                        collecting <= 1'b1;
                        collection_start_time <= local_clock;
                        sm_count <= 5'd0;
                        sm_received <= {MAX_SM{1'b0}};
                        sm_faulty <= 5'd0;
                    end

                    if (pcf_rx_priority < MAX_SM) begin
                        if (!sm_received[pcf_rx_priority]) begin
                            sm_received[pcf_rx_priority] <= 1'b1;
                            sm_clock_values[pcf_rx_priority] <= pcf_rx_clock_value;
                            sm_count <= sm_count + 5'd1;
                        end
                    end
                end

                if (collecting && (local_clock - collection_start_time >= precision_window_ns)) begin
                    collecting <= 1'b0;

                    if (compressed_valid && sm_count >= 5'd2) begin
                        pcf_send_req <= 1'b1;
                        pcf_type_out <= PCF_TYPE_INTEGRATE_P;
                        pcf_domain_out <= sync_domain;
                        pcf_priority_out <= sync_priority;
                        pcf_membership_new_out <= {CLOCK_WIDTH{1'b0}};
                        for (integer j = 0; j < MAX_SM; j = j + 1) begin
                            if (sm_received[j]) begin
                                pcf_membership_new_out[j] <= 1'b1;
                            end
                        end
                        pcf_cycle_out <= pcf_rx_cycle;

                        if (sync_state == SYNC_STATE_OFF || sync_state == SYNC_STATE_INIT) begin
                            integrate_count <= integrate_count + 4'd1;
                            if (integrate_count >= 4'd2) begin
                                sync_state <= SYNC_STATE_STABLE;
                            end else begin
                                sync_state <= SYNC_STATE_INTEGRATE;
                            end
                        end
                    end
                end

                if (sync_state == SYNC_STATE_OFF) begin
                    sync_state <= SYNC_STATE_INIT;
                end

                if (sync_loss_event) begin
                    sync_state <= SYNC_STATE_INTEGRATE;
                    integrate_count <= 4'd0;
                end
            end
        end
    end

endmodule
