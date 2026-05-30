import tte_defs::*;

module frame_assembler (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [1:0]  frame_type,
    input  wire [15:0] vl_id,
    input  wire [47:0] src_mac,
    input  wire [47:0] dst_mac,
    input  wire [3:0]  channel_mask,

    input  wire [7:0]  payload_data,
    input  wire        payload_valid,
    input  wire        payload_last,
    output wire        payload_ready,

    output reg  [7:0]  frame_data,
    output reg         frame_valid,
    output reg         frame_last,
    input  wire        frame_ready
);

    reg [7:0]  byte_cnt;
    reg        sending;
    reg [15:0] length_field;
    reg        calc_crc;
    reg [31:0] crc_val;

    assign payload_ready = !sending;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            frame_data  <= 8'd0;
            frame_valid <= 1'b0;
            frame_last  <= 1'b0;
            byte_cnt    <= 8'd0;
            sending     <= 1'b0;
            length_field <= 16'd0;
            calc_crc    <= 1'b0;
            crc_val     <= 32'hFFFFFFFF;
        end else begin
            frame_valid <= 1'b0;
            frame_last  <= 1'b0;

            if (payload_valid && !sending) begin
                sending  <= 1'b1;
                byte_cnt <= 8'd0;
                calc_crc <= 1'b1;
                crc_val  <= 32'hFFFFFFFF;
            end

            if (sending) begin
                frame_valid <= 1'b1;

                if (byte_cnt < 8'd6) begin
                    frame_data <= dst_mac[47 - 8*byte_cnt -: 8];
                end else if (byte_cnt < 8'd12) begin
                    frame_data <= src_mac[47 - 8*(byte_cnt-6) -: 8];
                end else if (byte_cnt == 8'd12) begin
                    case (frame_type)
                        FRAME_TYPE_TT:  frame_data <= CT_MARKER_TT[15:8];
                        FRAME_TYPE_RC:  frame_data <= CT_MARKER_RC[15:8];
                        FRAME_TYPE_PCF: frame_data <= CT_MARKER_PCF[15:8];
                        default:        frame_data <= 8'h08;
                    endcase
                end else if (byte_cnt == 8'd13) begin
                    case (frame_type)
                        FRAME_TYPE_TT:  frame_data <= CT_MARKER_TT[7:0];
                        FRAME_TYPE_RC:  frame_data <= CT_MARKER_RC[7:0];
                        FRAME_TYPE_PCF: frame_data <= CT_MARKER_PCF[7:0];
                        default:        frame_data <= 8'h00;
                    endcase
                end else if (byte_cnt == 8'd14) begin
                    frame_data <= vl_id[15:8];
                end else if (byte_cnt == 8'd15) begin
                    frame_data <= vl_id[7:0];
                end else begin
                    frame_data <= payload_data;
                    if (payload_last) begin
                        calc_crc <= 1'b0;
                    end
                end

                byte_cnt <= byte_cnt + 8'd1;

                if (payload_last && byte_cnt >= 8'd16) begin
                    frame_last <= 1'b1;
                    sending    <= 1'b0;
                end
            end
        end
    end

endmodule
