import tte_defs::*;

module led_status (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire [3:0]  sync_state,
    input  wire        ch0_link_up,
    input  wire        ch1_link_up,
    input  wire        error_active,

    output reg         led_sync,
    output reg         led_ch0_link,
    output reg         led_ch1_link,
    output reg         led_error
);

    reg [23:0] blink_counter;
    reg        blink_slow;
    reg        blink_fast;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            blink_counter <= 24'd0;
            blink_slow    <= 1'b0;
            blink_fast    <= 1'b0;
        end else begin
            blink_counter <= blink_counter + 24'd1;
            if (blink_counter == 24'd10_000_000) begin
                blink_fast <= ~blink_fast;
            end
            if (blink_counter == 24'd0) begin
                blink_slow <= ~blink_slow;
            end
        end
    end

    always @(*) begin
        case (sync_state)
            SYNC_STATE_OFF:       led_sync = 1'b0;
            SYNC_STATE_INIT:      led_sync = blink_slow;
            SYNC_STATE_INTEGRATE: led_sync = blink_slow;
            SYNC_STATE_TENTATIVE: led_sync = blink_fast;
            SYNC_STATE_STABLE:    led_sync = 1'b1;
            default:              led_sync = 1'b0;
        endcase
    end

    assign led_ch0_link = ch0_link_up;
    assign led_ch1_link = ch1_link_up;
    assign led_error    = error_active;

endmodule
