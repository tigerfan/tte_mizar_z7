import tte_defs::*;

module convergence_function #(
    parameter MAX_SM    = MAX_SM_COUNT,
    parameter CLK_WIDTH = LOCAL_CLOCK_WIDTH
) (
    input  wire                        clk_200m,
    input  wire                        rst_n,
    input  wire [MAX_SM*CLK_WIDTH-1:0] sm_clock_values_flat,
    input  wire [4:0]                  num_valid_sm,
    input  wire [4:0]                  num_faulty_sm,
    output reg  [CLK_WIDTH-1:0]        compressed_clock,
    output reg                         valid
);

    wire [MAX_SM*CLK_WIDTH-1:0] sorted_flat;
    wire [CLK_WIDTH-1:0] sorted_values [0:MAX_SM-1];

    odd_even_merge_sort #(
        .N(MAX_SM),
        .W(CLK_WIDTH)
    ) u_sort (
        .clk(clk_200m),
        .rst_n(rst_n),
        .din_flat(sm_clock_values_flat),
        .dout_flat(sorted_flat)
    );

    genvar gi;
    for (gi = 0; gi < MAX_SM; gi = gi + 1) begin : gen_unpack_sorted
        assign sorted_values[gi] = sorted_flat[gi*CLK_WIDTH +: CLK_WIDTH];
    end

    always @(*) begin
        valid = 1'b1;
        case (num_valid_sm)
            5'd1: compressed_clock = sorted_values[0];
            5'd2: compressed_clock = (sorted_values[0] + sorted_values[1]) >> 1;
            5'd3: compressed_clock = sorted_values[1];
            5'd4: compressed_clock = (sorted_values[1] + sorted_values[2]) >> 1;
            5'd5: compressed_clock = sorted_values[2];
            5'd6: compressed_clock = (sorted_values[2] + sorted_values[3]) >> 1;
            5'd7: compressed_clock = sorted_values[3];
            5'd8: compressed_clock = (sorted_values[3] + sorted_values[4]) >> 1;
            default: begin
                if (num_valid_sm > 2 * num_faulty_sm) begin
                    compressed_clock = (sorted_values[num_faulty_sm]
                                      + sorted_values[num_valid_sm - 1 - num_faulty_sm]) >> 1;
                end else begin
                    compressed_clock = {CLK_WIDTH{1'b0}};
                    valid = 1'b0;
                end
            end
        endcase
    end

endmodule
