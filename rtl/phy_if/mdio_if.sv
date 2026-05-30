import tte_defs::*;

module mdio_if (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire        mdio_req,
    input  wire        mdio_rw,
    input  wire [4:0]  phy_addr,
    input  wire [4:0]  reg_addr,
    input  wire [15:0] wr_data,

    output reg         mdio_ack,
    output reg  [15:0] rd_data,

    output reg         mdc,
    inout  wire        mdio
);

    reg [31:0] clk_div;
    reg        mdc_en;
    reg [5:0]  bit_cnt;
    reg [31:0] shift_reg;
    reg        mdio_oe;
    reg        mdio_out;
    reg        busy;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            clk_div  <= 32'd0;
            mdc      <= 1'b0;
            mdc_en   <= 1'b0;
        end else begin
            clk_div <= clk_div + 32'd1;
            if (clk_div >= 32'd99) begin
                clk_div <= 32'd0;
                mdc_en  <= 1'b1;
                mdc     <= ~mdc;
            end else begin
                mdc_en <= 1'b0;
            end
        end
    end

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            busy     <= 1'b0;
            bit_cnt  <= 6'd0;
            shift_reg <= 32'd0;
            mdio_oe  <= 1'b0;
            mdio_out <= 1'b1;
            mdio_ack <= 1'b0;
            rd_data  <= 16'd0;
        end else begin
            mdio_ack <= 1'b0;

            if (mdio_req && !busy) begin
                busy <= 1'b1;
                bit_cnt <= 6'd0;
                mdio_oe <= 1'b1;
                shift_reg <= {2'b01, mdio_rw, 2'b10, phy_addr, reg_addr,
                              2'b10, wr_data};
            end

            if (busy && mdc_en) begin
                if (bit_cnt < 32) begin
                    mdio_out <= shift_reg[31];
                    shift_reg <= shift_reg << 1;
                    bit_cnt <= bit_cnt + 6'd1;
                end else begin
                    busy <= 1'b0;
                    mdio_oe <= 1'b0;
                    mdio_ack <= 1'b1;
                end
            end
        end
    end

    assign mdio = mdio_oe ? mdio_out : 1'bz;

endmodule
