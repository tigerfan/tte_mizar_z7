import tte_defs::*;

module transparent_clock #(
    parameter TC_WIDTH = 32
) (
    input  wire                clk_200m,
    input  wire                rst_n,

    input  wire [TC_WIDTH-1:0] max_transparent_clock,
    input  wire [TC_WIDTH-1:0] transparent_clock_rx,
    input  wire [LOCAL_CLOCK_WIDTH-1:0] rx_timestamp,

    output reg  [LOCAL_CLOCK_WIDTH-1:0] permanence_point,
    output reg  [TC_WIDTH-1:0]          updated_transparent_clock
);

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            permanence_point       <= {LOCAL_CLOCK_WIDTH{1'b0}};
            updated_transparent_clock <= {TC_WIDTH{1'b0}};
        end else begin
            if (transparent_clock_rx < max_transparent_clock) begin
                permanence_point <= rx_timestamp
                                 + (max_transparent_clock - transparent_clock_rx);
            end else begin
                permanence_point <= rx_timestamp;
            end
            updated_transparent_clock <= transparent_clock_rx;
        end
    end

endmodule
