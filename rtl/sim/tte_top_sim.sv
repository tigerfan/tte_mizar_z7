import tte_defs::*;

module tte_top_sim (
    input  wire        clk_200m,
    input  wire        clk_125m,
    input  wire        rst_n,

    input  wire [1:0]  dip_switch,

    output wire        led_sync,
    output wire        led_ch0_link,
    output wire        led_ch1_link,
    output wire        led_error,

    input  wire        key1_raw,
    input  wire        key2_raw,
    input  wire        key3_raw,
    input  wire        key4_raw,

    output wire [7:0]  ch0_tx_data,
    output wire        ch0_tx_valid,
    output wire        ch0_tx_last,

    input  wire [7:0]  ch0_rx_data,
    input  wire        ch0_rx_valid,
    input  wire        ch0_rx_last,
    input  wire        ch0_link_up,

    output wire [7:0]  ch1_tx_data,
    output wire        ch1_tx_valid,
    output wire        ch1_tx_last,

    input  wire [7:0]  ch1_rx_data,
    input  wire        ch1_rx_valid,
    input  wire        ch1_rx_last,
    input  wire        ch1_link_up,

    output wire        irq_out
);

    wire [1:0]  sync_role;
    wire [7:0]  sync_domain;
    wire [7:0]  sync_priority;
    wire [31:0] integration_period_ns;
    wire [15:0] cluster_cycle_len;
    wire [31:0] precision_window_ns;
    wire [31:0] max_trans_clock_ns;
    wire [3:0]  channel_mask;

    wire [LOCAL_CLOCK_WIDTH-1:0] local_clock;
    wire [15:0]                  current_cycle;
    wire [3:0]                   sync_state;
    wire                         sync_stable;

    assign sync_role           = dip_switch;
    assign sync_domain         = 8'd1;
    assign sync_priority       = 8'd1;
    assign integration_period_ns = 32'd1_000_000;
    assign cluster_cycle_len   = 16'd100;
    assign precision_window_ns = 32'd10000;
    assign max_trans_clock_ns  = 32'd100000;
    assign channel_mask        = 4'b0011;

    pl_tte_engine u_engine (
        .clk_200m(clk_200m),
        .clk_125m(clk_125m),
        .clk_50m(clk_200m),
        .rst_n(rst_n),
        .sync_role(sync_role),
        .sync_domain(sync_domain),
        .sync_priority(sync_priority),
        .integration_period_ns(integration_period_ns),
        .cluster_cycle_len(cluster_cycle_len),
        .precision_window_ns(precision_window_ns),
        .max_transparent_clock_ns(max_trans_clock_ns),
        .channel_mask(channel_mask),
        .ch0_rx_data(ch0_rx_data),
        .ch0_rx_valid(ch0_rx_valid),
        .ch0_rx_last(ch0_rx_last),
        .ch0_link_up(ch0_link_up),
        .ch1_rx_data(ch1_rx_data),
        .ch1_rx_valid(ch1_rx_valid),
        .ch1_rx_last(ch1_rx_last),
        .ch1_link_up(ch1_link_up),
        .ch0_tx_data(ch0_tx_data),
        .ch0_tx_valid(ch0_tx_valid),
        .ch0_tx_last(ch0_tx_last),
        .ch0_tx_ready(1'b1),
        .ch1_tx_data(ch1_tx_data),
        .ch1_tx_valid(ch1_tx_valid),
        .ch1_tx_last(ch1_tx_last),
        .ch1_tx_ready(1'b1),
        .local_clock(local_clock),
        .current_integration_cycle(current_cycle),
        .sync_state_out(sync_state),
        .sync_stable(sync_stable),
        .irq_out(irq_out),
        .led_sync(led_sync),
        .led_ch0_link(led_ch0_link),
        .led_ch1_link(led_ch1_link),
        .led_error(led_error)
    );

endmodule
