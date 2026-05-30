import tte_defs::*;

module local_clock_adjust #(
    parameter CLOCK_WIDTH    = LOCAL_CLOCK_WIDTH,
    parameter MAX_CORRECTION = 32'd1000
) (
    input  wire                     clk_200m,
    input  wire                     rst_n,

    input  wire [CLOCK_WIDTH-1:0]   local_clock,
    input  wire [CLOCK_WIDTH-1:0]   compressed_clock,
    input  wire                     correction_enable,
    input  wire [31:0]              precision_window,

    output reg  [CLOCK_WIDTH-1:0]   correction_value,
    output reg                      correction_valid
);

    wire signed [CLOCK_WIDTH-1:0] diff;
    assign diff = $signed(compressed_clock) - $signed(local_clock);

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            correction_value <= {CLOCK_WIDTH{1'b0}};
            correction_valid <= 1'b0;
        end else if (correction_enable) begin
            if (diff > 0 && diff < precision_window) begin
                if (diff > MAX_CORRECTION) begin
                    correction_value <= MAX_CORRECTION;
                end else begin
                    correction_value <= diff;
                end
                correction_valid <= 1'b1;
            end else if (diff < 0 && (-diff) < precision_window) begin
                if (-diff > MAX_CORRECTION) begin
                    correction_value <= -MAX_CORRECTION;
                end else begin
                    correction_value <= diff;
                end
                correction_valid <= 1'b1;
            end else begin
                correction_value <= {CLOCK_WIDTH{1'b0}};
                correction_valid <= 1'b0;
            end
        end else begin
            correction_valid <= 1'b0;
        end
    end

endmodule
