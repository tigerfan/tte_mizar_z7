import tte_defs::*;

module crc_engine (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [7:0]  data_in,
    input  wire        data_valid,
    input  wire        data_last,
    input  wire        init_crc,

    output reg  [31:0] crc_out,
    output reg         crc_valid
);

    reg [31:0] crc_state;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            crc_state <= 32'hFFFFFFFF;
            crc_out   <= 32'd0;
            crc_valid <= 1'b0;
        end else begin
            crc_valid <= 1'b0;

            if (init_crc) begin
                crc_state <= 32'hFFFFFFFF;
            end else if (data_valid) begin
                crc_state <= crc32_next(crc_state, data_in);

                if (data_last) begin
                    crc_out   <= ~crc_state;
                    crc_valid <= 1'b1;
                end
            end
        end
    end

    function automatic [31:0] crc32_next;
        input [31:0] crc;
        input [7:0]  data;
        reg [31:0]   c;
        integer      i;
        begin
            c = crc;
            for (i = 0; i < 8; i = i + 1) begin
                if ((c[0] ^ data[i]) == 1'b1) begin
                    c = (c >> 1) ^ 32'hEDB88320;
                end else begin
                    c = c >> 1;
                end
            end
            crc32_next = c;
        end
    endfunction

endmodule
