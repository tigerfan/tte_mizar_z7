import tte_defs::*;

module rc_redundancy #(
    parameter SEQ_WIDTH = 16
) (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [15:0] ch0_vl_id,
    input  wire [SEQ_WIDTH-1:0] ch0_seq_num,
    input  wire        ch0_frame_valid,
    input  wire [7:0]  ch0_frame_data,
    input  wire        ch0_frame_last,

    input  wire [15:0] ch1_vl_id,
    input  wire [SEQ_WIDTH-1:0] ch1_seq_num,
    input  wire        ch1_frame_valid,
    input  wire [7:0]  ch1_frame_data,
    input  wire        ch1_frame_last,

    output reg  [15:0] merged_vl_id,
    output reg         merged_frame_valid,
    output reg  [7:0]  merged_frame_data,
    output reg         merged_frame_last,
    output reg         merged_channel
);

    reg [SEQ_WIDTH-1:0] last_accepted_seq [0:MAX_VL_COUNT-1];
    reg [15:0]          current_vl_id;
    reg [SEQ_WIDTH-1:0] current_seq;
    reg                 frame_in_progress;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            merged_frame_valid <= 1'b0;
            merged_vl_id       <= 16'd0;
            merged_channel     <= 1'd0;
            frame_in_progress  <= 1'b0;
            current_vl_id      <= 16'd0;
            current_seq        <= {SEQ_WIDTH{1'b0}};
            for (integer i = 0; i < MAX_VL_COUNT; i = i + 1) begin
                last_accepted_seq[i] <= {SEQ_WIDTH{1'b0}};
            end
        end else begin
            merged_frame_valid <= 1'b0;

            if (!frame_in_progress) begin
                if (ch0_frame_valid) begin
                    if (ch0_vl_id < MAX_VL_COUNT &&
                        ch0_seq_num != last_accepted_seq[ch0_vl_id]) begin
                        merged_frame_valid <= 1'b1;
                        merged_frame_data  <= ch0_frame_data;
                        merged_frame_last  <= ch0_frame_last;
                        merged_vl_id       <= ch0_vl_id;
                        merged_channel     <= 1'd0;
                        frame_in_progress  <= 1'b1;
                        current_vl_id      <= ch0_vl_id;
                        current_seq        <= ch0_seq_num;
                        if (ch0_frame_last) begin
                            last_accepted_seq[ch0_vl_id] <= ch0_seq_num;
                            frame_in_progress <= 1'b0;
                        end
                    end
                end else if (ch1_frame_valid) begin
                    if (ch1_vl_id < MAX_VL_COUNT &&
                        ch1_seq_num != last_accepted_seq[ch1_vl_id]) begin
                        merged_frame_valid <= 1'b1;
                        merged_frame_data  <= ch1_frame_data;
                        merged_frame_last  <= ch1_frame_last;
                        merged_vl_id       <= ch1_vl_id;
                        merged_channel     <= 1'd1;
                        frame_in_progress  <= 1'b1;
                        current_vl_id      <= ch1_vl_id;
                        current_seq        <= ch1_seq_num;
                        if (ch1_frame_last) begin
                            last_accepted_seq[ch1_vl_id] <= ch1_seq_num;
                            frame_in_progress <= 1'b0;
                        end
                    end
                end
            end else begin
                if (ch0_frame_valid && ch0_vl_id == current_vl_id) begin
                    merged_frame_valid <= 1'b1;
                    merged_frame_data  <= ch0_frame_data;
                    merged_frame_last  <= ch0_frame_last;
                    merged_channel     <= 1'd0;
                    if (ch0_frame_last) begin
                        last_accepted_seq[current_vl_id] <= current_seq;
                        frame_in_progress <= 1'b0;
                    end
                end else if (ch1_frame_valid && ch1_vl_id == current_vl_id) begin
                    merged_frame_valid <= 1'b1;
                    merged_frame_data  <= ch1_frame_data;
                    merged_frame_last  <= ch1_frame_last;
                    merged_channel     <= 1'd1;
                    if (ch1_frame_last) begin
                        last_accepted_seq[current_vl_id] <= current_seq;
                        frame_in_progress <= 1'b0;
                    end
                end
            end
        end
    end

endmodule
