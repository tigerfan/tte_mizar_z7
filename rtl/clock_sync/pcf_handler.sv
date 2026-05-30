import tte_defs::*;

module pcf_handler #(
    parameter CLOCK_WIDTH = LOCAL_CLOCK_WIDTH
) (
    input  wire                    clk_200m,
    input  wire                    rst_n,

    input  wire                    rx_frame_valid,
    input  wire [7:0]              rx_frame_data,
    input  wire                    rx_frame_last,
    input  wire [1:0]              rx_frame_type,

    output reg                     pcf_valid,
    output reg  [2:0]              pcf_type,
    output reg  [7:0]              pcf_domain,
    output reg  [7:0]              pcf_priority,
    output reg  [CLOCK_WIDTH-1:0]  pcf_clock_value,
    output reg  [CLOCK_WIDTH-1:0]  pcf_membership_new,
    output reg  [CLOCK_WIDTH-1:0]  pcf_membership,
    output reg  [15:0]             pcf_cycle,
    output reg  [31:0]             pcf_transparent_clock,

    input  wire                    tx_pcf_req,
    input  wire [2:0]              tx_pcf_type,
    input  wire [7:0]              tx_pcf_domain,
    input  wire [7:0]              tx_pcf_priority,
    input  wire [CLOCK_WIDTH-1:0]  tx_pcf_membership_new,
    input  wire [15:0]             tx_pcf_cycle,
    input  wire [CLOCK_WIDTH-1:0]  local_clock,
    input  wire [31:0]             max_transparent_clock,

    output reg                     tx_frame_valid,
    output reg  [7:0]              tx_frame_data,
    output reg                     tx_frame_last,
    output reg                     tx_frame_ready
);

    localparam PCF_FRAME_LEN   = 76;
    localparam PCF_HDR_OFFSET  = 14;
    localparam PCF_TYPE_OFFSET = 30;
    localparam PCF_DOMAIN_OFFSET = 31;
    localparam PCF_PRIORITY_OFFSET = 32;
    localparam PCF_CLOCK_OFFSET = 34;
    localparam PCF_MEMBERSHIP_NEW_OFFSET = 42;
    localparam PCF_MEMBERSHIP_OFFSET = 50;
    localparam PCF_CYCLE_OFFSET = 58;

    reg [7:0]  rx_buf [0:127];
    reg [6:0]  rx_byte_cnt;
    reg        rx_collecting;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            pcf_valid <= 1'b0;
            rx_byte_cnt <= 7'd0;
            rx_collecting <= 1'b0;
        end else begin
            pcf_valid <= 1'b0;

            if (rx_frame_valid && rx_frame_type == FRAME_TYPE_PCF) begin
                if (!rx_collecting) begin
                    rx_collecting <= 1'b1;
                    rx_byte_cnt <= 7'd0;
                end

                rx_buf[rx_byte_cnt] <= rx_frame_data;
                rx_byte_cnt <= rx_byte_cnt + 7'd1;

                if (rx_frame_last || rx_byte_cnt >= 7'd127) begin
                    rx_collecting <= 1'b0;

                    if (rx_byte_cnt >= 7'd59) begin
                        pcf_type <= {rx_buf[PCF_TYPE_OFFSET][2:0]};
                        pcf_domain <= rx_buf[PCF_DOMAIN_OFFSET];
                        pcf_priority <= rx_buf[PCF_PRIORITY_OFFSET];

                        pcf_clock_value <= {rx_buf[PCF_CLOCK_OFFSET+7], rx_buf[PCF_CLOCK_OFFSET+6],
                                            rx_buf[PCF_CLOCK_OFFSET+5], rx_buf[PCF_CLOCK_OFFSET+4],
                                            rx_buf[PCF_CLOCK_OFFSET+3], rx_buf[PCF_CLOCK_OFFSET+2],
                                            rx_buf[PCF_CLOCK_OFFSET+1], rx_buf[PCF_CLOCK_OFFSET]};

                        pcf_membership_new <= {rx_buf[PCF_MEMBERSHIP_NEW_OFFSET+7], rx_buf[PCF_MEMBERSHIP_NEW_OFFSET+6],
                                               rx_buf[PCF_MEMBERSHIP_NEW_OFFSET+5], rx_buf[PCF_MEMBERSHIP_NEW_OFFSET+4],
                                               rx_buf[PCF_MEMBERSHIP_NEW_OFFSET+3], rx_buf[PCF_MEMBERSHIP_NEW_OFFSET+2],
                                               rx_buf[PCF_MEMBERSHIP_NEW_OFFSET+1], rx_buf[PCF_MEMBERSHIP_NEW_OFFSET]};

                        pcf_cycle <= {rx_buf[PCF_CYCLE_OFFSET+1], rx_buf[PCF_CYCLE_OFFSET]};
                        pcf_valid <= 1'b1;
                    end
                end
            end else if (!rx_frame_valid) begin
                rx_collecting <= 1'b0;
            end
        end
    end

    reg [6:0]  tx_byte_cnt;
    reg        tx_sending;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            tx_frame_valid <= 1'b0;
            tx_frame_last  <= 1'b0;
            tx_frame_data  <= 8'd0;
            tx_frame_ready <= 1'b1;
            tx_sending     <= 1'b0;
            tx_byte_cnt    <= 7'd0;
        end else begin
            tx_frame_valid <= 1'b0;
            tx_frame_last  <= 1'b0;

            if (tx_pcf_req && !tx_sending && tx_frame_ready) begin
                tx_sending  <= 1'b1;
                tx_byte_cnt <= 7'd0;
            end

            if (tx_sending) begin
                tx_frame_valid <= 1'b1;
                case (tx_byte_cnt)
                    7'd0:  tx_frame_data <= MAC_DST_PCF[47:40];
                    7'd1:  tx_frame_data <= MAC_DST_PCF[39:32];
                    7'd2:  tx_frame_data <= MAC_DST_PCF[31:24];
                    7'd3:  tx_frame_data <= MAC_DST_PCF[23:16];
                    7'd4:  tx_frame_data <= MAC_DST_PCF[15:8];
                    7'd5:  tx_frame_data <= MAC_DST_PCF[7:0];

                    7'd12: tx_frame_data <= CT_MARKER_PCF[15:8];
                    7'd13: tx_frame_data <= CT_MARKER_PCF[7:0];

                    7'd30: tx_frame_data <= {5'b0, tx_pcf_type};
                    7'd31: tx_frame_data <= tx_pcf_domain;
                    7'd32: tx_frame_data <= tx_pcf_priority;
                    default: tx_frame_data <= 8'd0;
                endcase

                tx_byte_cnt <= tx_byte_cnt + 7'd1;

                if (tx_byte_cnt >= PCF_FRAME_LEN - 1) begin
                    tx_frame_last <= 1'b1;
                    tx_sending    <= 1'b0;
                end
            end
        end
    end

endmodule
