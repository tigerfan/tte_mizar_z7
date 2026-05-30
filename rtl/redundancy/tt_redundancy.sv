import tte_defs::*;

module tt_redundancy (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [15:0] ch0_vl_id,
    input  wire [LOCAL_CLOCK_WIDTH-1:0] ch0_rx_timestamp,
    input  wire        ch0_frame_valid,
    input  wire [7:0]  ch0_frame_data,
    input  wire        ch0_frame_last,

    input  wire [15:0] ch1_vl_id,
    input  wire [LOCAL_CLOCK_WIDTH-1:0] ch1_rx_timestamp,
    input  wire        ch1_frame_valid,
    input  wire [7:0]  ch1_frame_data,
    input  wire        ch1_frame_last,

    output reg  [15:0] merged_vl_id,
    output reg  [LOCAL_CLOCK_WIDTH-1:0] merged_timestamp,
    output reg         merged_frame_valid,
    output reg  [7:0]  merged_frame_data,
    output reg         merged_frame_last,
    output reg         merged_channel
);

    reg [15:0] accepted_vl_id;
    reg [LOCAL_CLOCK_WIDTH-1:0] accepted_time;
    reg        vl_accepted;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            vl_accepted        <= 1'b0;
            merged_frame_valid <= 1'b0;
            merged_vl_id       <= 16'd0;
            merged_timestamp   <= {LOCAL_CLOCK_WIDTH{1'b0}};
            merged_channel     <= 1'd0;
        end else begin
            merged_frame_valid <= 1'b0;

            if (ch0_frame_valid && !vl_accepted) begin
                merged_frame_data  <= ch0_frame_data;
                merged_frame_last  <= ch0_frame_last;
                merged_frame_valid <= 1'b1;
                merged_channel     <= 1'd0;
                if (ch0_frame_last) begin
                    vl_accepted <= 1'b0;
                end else begin
                    vl_accepted  <= 1'b1;
                    accepted_vl_id <= ch0_vl_id;
                    accepted_time  <= ch0_rx_timestamp;
                    merged_vl_id   <= ch0_vl_id;
                    merged_timestamp <= ch0_rx_timestamp;
                end
            end else if (ch1_frame_valid && !vl_accepted) begin
                merged_frame_data  <= ch1_frame_data;
                merged_frame_last  <= ch1_frame_last;
                merged_frame_valid <= 1'b1;
                merged_channel     <= 1'd1;
                if (ch1_frame_last) begin
                    vl_accepted <= 1'b0;
                end else begin
                    vl_accepted  <= 1'b1;
                    accepted_vl_id <= ch1_vl_id;
                    accepted_time  <= ch1_rx_timestamp;
                    merged_vl_id   <= ch1_vl_id;
                    merged_timestamp <= ch1_rx_timestamp;
                end
            end else if (ch0_frame_valid && vl_accepted && ch0_vl_id == accepted_vl_id) begin
                merged_frame_data  <= ch0_frame_data;
                merged_frame_last  <= ch0_frame_last;
                merged_frame_valid <= 1'b1;
                merged_channel     <= 1'd0;
                if (ch0_frame_last) vl_accepted <= 1'b0;
            end else if (ch1_frame_valid && vl_accepted && ch1_vl_id == accepted_vl_id) begin
                merged_frame_data  <= ch1_frame_data;
                merged_frame_last  <= ch1_frame_last;
                merged_frame_valid <= 1'b1;
                merged_channel     <= 1'd1;
                if (ch1_frame_last) vl_accepted <= 1'b0;
            end

            if (ch0_frame_last || ch1_frame_last) begin
                vl_accepted <= 1'b0;
            end
        end
    end

endmodule
