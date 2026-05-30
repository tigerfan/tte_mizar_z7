import tte_defs::*;

module key_control (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire        key1_raw,
    input  wire        key2_raw,
    input  wire        key3_raw,
    input  wire        key4_raw,

    output reg         key1_press,
    output reg         key2_press,
    output reg         key3_press,
    output reg         key4_press,

    output reg  [1:0]  sync_role_switch,
    output reg         sync_reset_req,
    output reg         diag_trigger
);

    reg [19:0] key1_cnt, key2_cnt, key3_cnt, key4_cnt;
    reg        key1_prev, key2_prev, key3_prev, key4_prev;
    reg [1:0]  current_role;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            key1_cnt <= 20'd0;
            key2_cnt <= 20'd0;
            key3_cnt <= 20'd0;
            key4_cnt <= 20'd0;
            key1_press <= 1'b0;
            key2_press <= 1'b0;
            key3_press <= 1'b0;
            key4_press <= 1'b0;
            key1_prev <= 1'b1;
            key2_prev <= 1'b1;
            key3_prev <= 1'b1;
            key4_prev <= 1'b1;
            sync_role_switch <= 2'b00;
            sync_reset_req   <= 1'b0;
            diag_trigger     <= 1'b0;
            current_role     <= SYNC_ROLE_SM;
        end else begin
            key1_press <= 1'b0;
            key2_press <= 1'b0;
            key3_press <= 1'b0;
            key4_press <= 1'b0;
            sync_reset_req <= 1'b0;
            diag_trigger   <= 1'b0;

            if (key1_raw == 1'b0) begin
                if (key1_cnt < 20'd1_000_000) key1_cnt <= key1_cnt + 20'd1;
            end else begin
                if (key1_cnt >= 20'd1_000_000 && key1_prev == 1'b0) begin
                    key1_press <= 1'b1;
                    case (current_role)
                        SYNC_ROLE_SM: current_role <= SYNC_ROLE_CM;
                        SYNC_ROLE_CM: current_role <= SYNC_ROLE_SC;
                        SYNC_ROLE_SC: current_role <= SYNC_ROLE_SM;
                        default:      current_role <= SYNC_ROLE_SM;
                    endcase
                    sync_role_switch <= current_role;
                end
                key1_cnt <= 20'd0;
            end
            key1_prev <= key1_raw;

            if (key2_raw == 1'b0) begin
                if (key2_cnt < 20'd1_000_000) key2_cnt <= key2_cnt + 20'd1;
            end else begin
                if (key2_cnt >= 20'd1_000_000 && key2_prev == 1'b0) begin
                    key2_press <= 1'b1;
                    sync_reset_req <= 1'b1;
                end
                key2_cnt <= 20'd0;
            end
            key2_prev <= key2_raw;

            if (key3_raw == 1'b0) begin
                if (key3_cnt < 20'd1_000_000) key3_cnt <= key3_cnt + 20'd1;
            end else begin
                if (key3_cnt >= 20'd1_000_000 && key3_prev == 1'b0) begin
                    key3_press <= 1'b1;
                    diag_trigger <= 1'b1;
                end
                key3_cnt <= 20'd0;
            end
            key3_prev <= key3_raw;

            key4_prev <= key4_raw;
        end
    end

endmodule
