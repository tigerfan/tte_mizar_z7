import tte_defs::*;

module frame_classifier (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [7:0]  rx_data,
    input  wire        rx_valid,
    input  wire        rx_last,
    input  wire        rx_start,

    output reg  [1:0]  frame_type,
    output reg         frame_type_valid,
    output reg  [15:0] ct_marker,
    output reg  [15:0] vl_id
);

    reg [7:0]  byte_cnt;
    reg [15:0] ethertype_reg;
    reg        classifying;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            frame_type       <= 2'b00;
            frame_type_valid <= 1'b0;
            ct_marker        <= 16'd0;
            vl_id            <= 16'd0;
            byte_cnt         <= 8'd0;
            ethertype_reg    <= 16'd0;
            classifying      <= 1'b0;
        end else begin
            frame_type_valid <= 1'b0;

            if (rx_start) begin
                byte_cnt    <= 8'd0;
                classifying <= 1'b1;
                frame_type  <= FRAME_TYPE_BE;
            end

            if (rx_valid && classifying) begin
                byte_cnt <= byte_cnt + 8'd1;

                if (byte_cnt == 8'd12) begin
                    ethertype_reg[15:8] <= rx_data;
                end else if (byte_cnt == 8'd13) begin
                    ethertype_reg[7:0] <= rx_data;
                    ct_marker <= ethertype_reg;

                    case (ethertype_reg)
                        CT_MARKER_TT: begin
                            frame_type <= FRAME_TYPE_TT;
                        end
                        CT_MARKER_RC: begin
                            frame_type <= FRAME_TYPE_RC;
                        end
                        CT_MARKER_PCF: begin
                            frame_type <= FRAME_TYPE_PCF;
                        end
                        default: begin
                            frame_type <= FRAME_TYPE_BE;
                        end
                    endcase
                    frame_type_valid <= 1'b1;
                end

                if (byte_cnt == 8'd16) begin
                    vl_id[15:8] <= rx_data;
                end else if (byte_cnt == 8'd17) begin
                    vl_id[7:0] <= rx_data;
                end

                if (rx_last) begin
                    classifying <= 1'b0;
                end
            end
        end
    end

endmodule
