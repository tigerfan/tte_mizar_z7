import tte_defs::*;

module frame_parser (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [7:0]  rx_data,
    input  wire        rx_valid,
    input  wire        rx_last,

    output reg  [47:0] dst_mac,
    output reg  [47:0] src_mac,
    output reg  [15:0] ethertype,
    output reg  [15:0] vl_id_out,
    output reg  [7:0]  payload_data,
    output reg         payload_valid,
    output reg         payload_last,
    output reg         frame_error
);

    reg [7:0]  byte_cnt;
    reg        parsing;
    reg [15:0] fcs_received;
    reg [31:0] crc_calc;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            dst_mac       <= 48'd0;
            src_mac       <= 48'd0;
            ethertype     <= 16'd0;
            vl_id_out     <= 16'd0;
            payload_data  <= 8'd0;
            payload_valid <= 1'b0;
            payload_last  <= 1'b0;
            frame_error   <= 1'b0;
            byte_cnt      <= 8'd0;
            parsing       <= 1'b0;
            crc_calc      <= 32'hFFFFFFFF;
        end else begin
            payload_valid <= 1'b0;
            payload_last  <= 1'b0;
            frame_error   <= 1'b0;

            if (rx_valid) begin
                if (!parsing) begin
                    parsing  <= 1'b1;
                    byte_cnt <= 8'd0;
                    crc_calc <= 32'hFFFFFFFF;
                end

                crc_calc = crc32_next(crc_calc, rx_data);

                case (byte_cnt)
                    8'd0: dst_mac[47:40] <= rx_data;
                    8'd1: dst_mac[39:32] <= rx_data;
                    8'd2: dst_mac[31:24] <= rx_data;
                    8'd3: dst_mac[23:16] <= rx_data;
                    8'd4: dst_mac[15:8]  <= rx_data;
                    8'd5: dst_mac[7:0]   <= rx_data;
                    8'd6: src_mac[47:40] <= rx_data;
                    8'd7: src_mac[39:32] <= rx_data;
                    8'd8: src_mac[31:24] <= rx_data;
                    8'd9: src_mac[23:16] <= rx_data;
                    8'd10: src_mac[15:8] <= rx_data;
                    8'd11: src_mac[7:0]  <= rx_data;
                    8'd12: ethertype[15:8] <= rx_data;
                    8'd13: ethertype[7:0]  <= rx_data;
                    8'd14: vl_id_out[15:8] <= rx_data;
                    8'd15: vl_id_out[7:0]  <= rx_data;
                    default: begin
                        payload_data  <= rx_data;
                        payload_valid <= 1'b1;
                    end
                endcase

                byte_cnt <= byte_cnt + 8'd1;

                if (rx_last) begin
                    payload_last <= 1'b1;
                    parsing      <= 1'b0;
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
