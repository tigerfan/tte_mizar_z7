import tte_defs::*;

module schedule_table #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 64,
    parameter DEPTH      = 256
) (
    input  wire                        clk_200m,
    input  wire                        rst_n,

    input  wire [ADDR_WIDTH-1:0]       ps_addr,
    input  wire [DATA_WIDTH-1:0]       ps_wr_data,
    input  wire                        ps_wr_en,
    output wire [DATA_WIDTH-1:0]       ps_rd_data,

    input  wire [ADDR_WIDTH-1:0]       pl_addr,
    output wire [DATA_WIDTH-1:0]       pl_rd_data,

    input  wire                        load_req,
    input  wire [15:0]                 load_count,
    output reg                         load_done
);

    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    assign ps_rd_data = mem[ps_addr];
    assign pl_rd_data = mem[pl_addr];

    always @(posedge clk_200m) begin
        if (ps_wr_en) begin
            mem[ps_addr] <= ps_wr_data;
        end
    end

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            load_done <= 1'b0;
        end else begin
            load_done <= 1'b0;
            if (load_req) begin
                load_done <= 1'b1;
            end
        end
    end

endmodule
