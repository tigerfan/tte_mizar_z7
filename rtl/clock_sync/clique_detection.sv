import tte_defs::*;

module clique_detection #(
    parameter CLOCK_WIDTH = LOCAL_CLOCK_WIDTH,
    parameter MAX_SM      = MAX_SM_COUNT
) (
    input  wire                    clk_200m,
    input  wire                    rst_n,

    input  wire [CLOCK_WIDTH-1:0]  current_membership,
    input  wire [CLOCK_WIDTH-1:0]  received_membership,
    input  wire                    pcf_valid,

    input  wire [31:0]             clique_detect_window_ns,
    input  wire [CLOCK_WIDTH-1:0]  local_clock,

    output reg                     clique_detected,
    output reg  [CLOCK_WIDTH-1:0]  clique_membership
);

    reg [CLOCK_WIDTH-1:0] stored_memberships [0:3];
    reg [1:0]             membership_idx;
    reg [63:0]            last_membership_time;
    reg                   first_pcf_in_window;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            clique_detected    <= 1'b0;
            clique_membership  <= {CLOCK_WIDTH{1'b0}};
            membership_idx     <= 2'd0;
            last_membership_time <= 64'd0;
            first_pcf_in_window <= 1'b0;
            for (integer i = 0; i < 4; i = i + 1) begin
                stored_memberships[i] <= {CLOCK_WIDTH{1'b0}};
            end
        end else begin
            clique_detected <= 1'b0;

            if (pcf_valid) begin
                if (!first_pcf_in_window) begin
                    first_pcf_in_window <= 1'b1;
                    last_membership_time <= local_clock;
                    stored_memberships[membership_idx] <= received_membership;
                    membership_idx <= membership_idx + 2'd1;
                end else if (local_clock - last_membership_time < clique_detect_window_ns) begin
                    stored_memberships[membership_idx] <= received_membership;
                    membership_idx <= membership_idx + 2'd1;
                    last_membership_time <= local_clock;
                end else begin
                    first_pcf_in_window <= 1'b1;
                    last_membership_time <= local_clock;
                    stored_memberships[0] <= received_membership;
                    membership_idx <= 2'd1;
                    for (integer i = 1; i < 4; i = i + 1) begin
                        stored_memberships[i] <= {CLOCK_WIDTH{1'b0}};
                    end
                end

                if (membership_idx >= 2'd2) begin
                    reg mismatch_found;
                    mismatch_found = 1'b0;
                    for (integer j = 0; j < 3; j = j + 1) begin
                        for (integer k = j + 1; k < 4; k = k + 1) begin
                            if (stored_memberships[j] != stored_memberships[k] &&
                                stored_memberships[j] != {CLOCK_WIDTH{1'b0}} &&
                                stored_memberships[k] != {CLOCK_WIDTH{1'b0}}) begin
                                mismatch_found = 1'b1;
                            end
                        end
                    end
                    if (mismatch_found) begin
                        clique_detected <= 1'b1;
                        clique_membership <= received_membership;
                    end
                end
            end
        end
    end

endmodule
