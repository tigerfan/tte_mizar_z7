import tte_defs::*;

module sync_diagnostics (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [3:0]  sync_state,
    input  wire        sync_state_valid,
    input  wire        correction_valid,
    input  wire        clique_detected,
    input  wire        sync_loss_event,

    output reg  [31:0] sync_error_count,
    output reg  [31:0] clique_event_count,
    output reg  [31:0] sync_loss_count,
    output reg  [31:0] total_corrections
);

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            sync_error_count  <= 32'd0;
            clique_event_count <= 32'd0;
            sync_loss_count   <= 32'd0;
            total_corrections <= 32'd0;
        end else begin
            if (correction_valid) begin
                total_corrections <= total_corrections + 32'd1;
            end

            if (clique_detected) begin
                clique_event_count <= clique_event_count + 32'd1;
            end

            if (sync_loss_event) begin
                sync_loss_count <= sync_loss_count + 32'd1;
            end

            if (sync_state_valid && sync_state == SYNC_STATE_OFF) begin
                sync_error_count <= sync_error_count + 32'd1;
            end
        end
    end

endmodule
