import tte_defs::*;

module odd_even_merge_sort #(
    parameter N = 8,
    parameter W = 64
) (
    input  wire             clk,
    input  wire             rst_n,
    input  wire [N*W-1:0]   din_flat,
    output wire [N*W-1:0]   dout_flat
);

    wire [W-1:0] din [0:N-1];
    wire [W-1:0] dout [0:N-1];

    genvar gi;
    for (gi = 0; gi < N; gi = gi + 1) begin : gen_unpack
        assign din[gi] = din_flat[gi*W +: W];
        assign dout_flat[gi*W +: W] = dout[gi];
    end

    generate
        if (N == 1) begin : gen_single
            assign dout[0] = din[0];
        end else if (N == 2) begin : gen_base
            assign dout[0] = (din[0] <= din[1]) ? din[0] : din[1];
            assign dout[1] = (din[0] <= din[1]) ? din[1] : din[0];
        end else begin : gen_recursive
            wire [N/2*W-1:0] even_in_flat;
            wire [N/2*W-1:0] even_out_flat;
            wire [N/2*W-1:0] odd_in_flat;
            wire [N/2*W-1:0] odd_out_flat;

            for (gi = 0; gi < N/2; gi = gi + 1) begin : gen_split
                assign even_in_flat[gi*W +: W] = din[2*gi];
                assign odd_in_flat[gi*W +: W]  = din[2*gi+1];
            end

            odd_even_merge_sort #(.N(N/2), .W(W)) u_even (
                .clk(clk), .rst_n(rst_n),
                .din_flat(even_in_flat),
                .dout_flat(even_out_flat)
            );

            odd_even_merge_sort #(.N(N/2), .W(W)) u_odd (
                .clk(clk), .rst_n(rst_n),
                .din_flat(odd_in_flat),
                .dout_flat(odd_out_flat)
            );

            wire [W-1:0] even_sorted [0:N/2-1];
            wire [W-1:0] odd_sorted  [0:N/2-1];

            for (gi = 0; gi < N/2; gi = gi + 1) begin : gen_unpack_sorted
                assign even_sorted[gi] = even_out_flat[gi*W +: W];
                assign odd_sorted[gi]  = odd_out_flat[gi*W +: W];
            end

            assign dout[0] = even_sorted[0];

            for (gi = 0; gi < N/2 - 1; gi = gi + 1) begin : gen_merge
                wire [W-1:0] lo;
                wire [W-1:0] hi;
                assign lo = (even_sorted[gi] <= odd_sorted[gi]) ?
                            even_sorted[gi] : odd_sorted[gi];
                assign hi = (even_sorted[gi] <= odd_sorted[gi]) ?
                            odd_sorted[gi] : even_sorted[gi];
                assign dout[2*gi+1] = lo;
                assign dout[2*gi+2] = hi;
            end

            assign dout[N-1] = odd_sorted[N/2-1];
        end
    endgenerate

endmodule
