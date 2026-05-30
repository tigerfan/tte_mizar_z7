import tte_defs::*;

module channel_manager (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [3:0]  channel_mask,
    input  wire        ch0_link_up,
    input  wire        ch1_link_up,

    output reg  [3:0]  active_channels,
    output reg         ch0_enabled,
    output reg         ch1_enabled,
    output reg         all_channels_down
);

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            active_channels   <= 4'd0;
            ch0_enabled       <= 1'b0;
            ch1_enabled       <= 1'b0;
            all_channels_down <= 1'b1;
        end else begin
            ch0_enabled = channel_mask[0] && ch0_link_up;
            ch1_enabled = channel_mask[1] && ch1_link_up;

            active_channels[0] = ch0_enabled;
            active_channels[1] = ch1_enabled;

            all_channels_down = !(ch0_enabled || ch1_enabled);
        end
    end

endmodule
