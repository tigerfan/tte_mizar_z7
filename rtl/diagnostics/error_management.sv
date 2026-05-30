import tte_defs::*;

module error_management (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire        sync_error,
    input  wire        tt_error,
    input  wire        rc_error,
    input  wire        clique_error,
    input  wire        channel_error,

    output reg         irq_out,
    output reg  [31:0] error_status,
    output reg  [31:0] error_mask
);

    reg [31:0] error_latch;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            error_status <= 32'd0;
            error_latch  <= 32'd0;
            irq_out      <= 1'b0;
            error_mask   <= 32'hFFFFFFFF;
        end else begin
            if (sync_error)    error_latch[0] <= 1'b1;
            if (tt_error)      error_latch[1] <= 1'b1;
            if (rc_error)      error_latch[2] <= 1'b1;
            if (clique_error)  error_latch[3] <= 1'b1;
            if (channel_error) error_latch[4] <= 1'b1;

            error_status <= error_latch;
            irq_out <= |(error_latch & error_mask);
        end
    end

endmodule
