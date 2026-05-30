import tte_defs::*;

module pl_tte_engine (
    input  wire        clk_200m,
    input  wire        clk_125m,
    input  wire        clk_50m,
    input  wire        rst_n,

    input  wire [1:0]  sync_role,
    input  wire [7:0]  sync_domain,
    input  wire [7:0]  sync_priority,
    input  wire [31:0] integration_period_ns,
    input  wire [15:0] cluster_cycle_len,
    input  wire [31:0] precision_window_ns,
    input  wire [31:0] max_transparent_clock_ns,

    input  wire [3:0]  channel_mask,

    input  wire [7:0]  ch0_rx_data,
    input  wire        ch0_rx_valid,
    input  wire        ch0_rx_last,
    input  wire        ch0_link_up,

    input  wire [7:0]  ch1_rx_data,
    input  wire        ch1_rx_valid,
    input  wire        ch1_rx_last,
    input  wire        ch1_link_up,

    output wire [7:0]  ch0_tx_data,
    output wire        ch0_tx_valid,
    output wire        ch0_tx_last,
    input  wire        ch0_tx_ready,

    output wire [7:0]  ch1_tx_data,
    output wire        ch1_tx_valid,
    output wire        ch1_tx_last,
    input  wire        ch1_tx_ready,

    output wire [LOCAL_CLOCK_WIDTH-1:0] local_clock,
    output wire [15:0] current_integration_cycle,
    output wire [3:0]  sync_state_out,
    output wire        sync_stable,

    output wire        irq_out,
    output wire        led_sync,
    output wire        led_ch0_link,
    output wire        led_ch1_link,
    output wire        led_error
);

    wire [LOCAL_CLOCK_WIDTH-1:0] clock_correction;
    wire                         correction_valid;
    wire [LOCAL_CLOCK_WIDTH-1:0] compressed_clock;
    wire                         compressed_valid;

    wire                         sm_pcf_send_req;
    wire [2:0]                   sm_pcf_type;
    wire [7:0]                   sm_pcf_domain;
    wire [7:0]                   sm_pcf_priority;
    wire [LOCAL_CLOCK_WIDTH-1:0] sm_pcf_membership_new;
    wire [15:0]                  sm_pcf_cycle;
    wire [3:0]                   sm_sync_state;
    wire                         sm_sync_state_valid;

    wire                         cm_pcf_send_req;
    wire [2:0]                   cm_pcf_type;
    wire [7:0]                   cm_pcf_domain;
    wire [7:0]                   cm_pcf_priority;
    wire [LOCAL_CLOCK_WIDTH-1:0] cm_pcf_membership_new;
    wire [15:0]                  cm_pcf_cycle;
    wire [3:0]                   cm_sync_state;
    wire                         cm_sync_state_valid;

    wire [LOCAL_CLOCK_WIDTH-1:0] sc_clock_correction;
    wire                         sc_correction_valid;
    wire [15:0]                  sc_current_cycle;
    wire [3:0]                   sc_sync_state;
    wire                         sc_sync_state_valid;

    wire                         pcf_rx_valid;
    wire [2:0]                   pcf_rx_type;
    wire [7:0]                   pcf_rx_domain;
    wire [7:0]                   pcf_rx_priority;
    wire [LOCAL_CLOCK_WIDTH-1:0] pcf_rx_clock_value;
    wire [LOCAL_CLOCK_WIDTH-1:0] pcf_rx_membership_new;
    wire [15:0]                  pcf_rx_cycle;

    wire                         clique_detected;
    wire [LOCAL_CLOCK_WIDTH-1:0] clique_membership;

    wire                         enable_sm, enable_cm, enable_sc;

    wire [1:0]                   rx_frame_type;
    wire                         rx_frame_type_valid;
    wire [15:0]                  rx_ct_marker;
    wire [15:0]                  rx_vl_id;

    wire [15:0]                  merged_vl_id;
    wire [LOCAL_CLOCK_WIDTH-1:0] merged_timestamp;
    wire                         merged_frame_valid;
    wire [7:0]                   merged_frame_data;
    wire                         merged_frame_last;
    wire                         merged_channel;

    wire                         ch0_enabled, ch1_enabled;
    wire [3:0]                   active_channels;
    wire                         all_channels_down;

    wire [31:0]                  sync_error_count;
    wire [31:0]                  clique_event_count;
    wire [31:0]                  sync_loss_count;
    wire [31:0]                  total_corrections;

    wire                         sync_loss_event;
    wire                         error_active;

    assign sync_loss_event = 1'b0;
    assign error_active = 1'b0;

    sync_role_config u_role_config (
        .sync_role(sync_role),
        .enable_sm(enable_sm),
        .enable_cm(enable_cm),
        .enable_sc(enable_sc)
    );

    precise_timestamp u_timestamp (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .ts_capture_tx(1'b0),
        .ts_capture_rx(ch0_rx_valid),
        .clock_correction(correction_valid ? clock_correction : {LOCAL_CLOCK_WIDTH{1'b0}}),
        .local_clock(local_clock),
        .tx_timestamp(),
        .rx_timestamp()
    );

    sync_master_fsm u_sm_fsm (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .sync_role(sync_role),
        .sync_domain(sync_domain),
        .sync_priority(sync_priority),
        .integration_period_ns(integration_period_ns),
        .cluster_cycle_len(cluster_cycle_len),
        .local_clock(local_clock),
        .current_integration_cycle(current_integration_cycle),
        .pcf_send_req(sm_pcf_send_req),
        .pcf_type_out(sm_pcf_type),
        .pcf_domain_out(sm_pcf_domain),
        .pcf_priority_out(sm_pcf_priority),
        .pcf_membership_new_out(sm_pcf_membership_new),
        .pcf_cycle_out(sm_pcf_cycle),
        .pcf_send_done(1'b1),
        .sync_loss_event(sync_loss_event),
        .sync_state(sm_sync_state),
        .sync_state_valid(sm_sync_state_valid)
    );

    compression_master_fsm u_cm_fsm (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .sync_role(sync_role),
        .sync_domain(sync_domain),
        .sync_priority(sync_priority),
        .integration_period_ns(integration_period_ns),
        .precision_window_ns(precision_window_ns),
        .pcf_rx_valid(pcf_rx_valid),
        .pcf_rx_type(pcf_rx_type),
        .pcf_rx_domain(pcf_rx_domain),
        .pcf_rx_priority(pcf_rx_priority),
        .pcf_rx_membership(pcf_rx_membership_new),
        .pcf_rx_clock_value(pcf_rx_clock_value),
        .pcf_rx_cycle(pcf_rx_cycle),
        .local_clock(local_clock),
        .pcf_send_req(cm_pcf_send_req),
        .pcf_type_out(cm_pcf_type),
        .pcf_domain_out(cm_pcf_domain),
        .pcf_priority_out(cm_pcf_priority),
        .pcf_membership_new_out(cm_pcf_membership_new),
        .pcf_cycle_out(cm_pcf_cycle),
        .pcf_send_done(1'b1),
        .sync_loss_event(sync_loss_event),
        .sync_state(cm_sync_state),
        .sync_state_valid(cm_sync_state_valid)
    );

    sync_client_fsm u_sc_fsm (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .sync_role(sync_role),
        .sync_domain(sync_domain),
        .precision_window_ns(precision_window_ns),
        .pcf_rx_valid(pcf_rx_valid),
        .pcf_rx_type(pcf_rx_type),
        .pcf_rx_domain(pcf_rx_domain),
        .pcf_rx_clock_value(pcf_rx_clock_value),
        .pcf_rx_membership_new(pcf_rx_membership_new),
        .pcf_rx_cycle(pcf_rx_cycle),
        .local_clock(local_clock),
        .permanence_point({LOCAL_CLOCK_WIDTH{1'b0}}),
        .clock_correction(sc_clock_correction),
        .correction_valid(sc_correction_valid),
        .current_integration_cycle(sc_current_cycle),
        .sync_state(sc_sync_state),
        .sync_state_valid(sc_sync_state_valid)
    );

    assign clock_correction = enable_sc ? sc_clock_correction :
                              enable_cm ? {LOCAL_CLOCK_WIDTH{1'b0}} :
                              {LOCAL_CLOCK_WIDTH{1'b0}};
    assign correction_valid = enable_sc ? sc_correction_valid : 1'b0;

    assign current_integration_cycle = enable_sc ? sc_current_cycle : 16'd0;

    assign sync_state_out = enable_sm ? sm_sync_state :
                            enable_cm ? cm_sync_state :
                            enable_sc ? sc_sync_state : SYNC_STATE_OFF;
    assign sync_stable = (sync_state_out == SYNC_STATE_STABLE);

    clique_detection u_clique_det (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .current_membership({LOCAL_CLOCK_WIDTH{1'b0}}),
        .received_membership(pcf_rx_membership_new),
        .pcf_valid(pcf_rx_valid),
        .clique_detect_window_ns(precision_window_ns),
        .local_clock(local_clock),
        .clique_detected(clique_detected),
        .clique_membership(clique_membership)
    );

    frame_classifier u_frame_class (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .rx_data(ch0_rx_data),
        .rx_valid(ch0_rx_valid),
        .rx_last(ch0_rx_last),
        .rx_start(1'b0),
        .frame_type(rx_frame_type),
        .frame_type_valid(rx_frame_type_valid),
        .ct_marker(rx_ct_marker),
        .vl_id(rx_vl_id)
    );

    channel_manager u_ch_mgr (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .channel_mask(channel_mask),
        .ch0_link_up(ch0_link_up),
        .ch1_link_up(ch1_link_up),
        .active_channels(active_channels),
        .ch0_enabled(ch0_enabled),
        .ch1_enabled(ch1_enabled),
        .all_channels_down(all_channels_down)
    );

    tt_redundancy u_tt_red (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .ch0_vl_id(rx_vl_id),
        .ch0_rx_timestamp({LOCAL_CLOCK_WIDTH{1'b0}}),
        .ch0_frame_valid(ch0_rx_valid && rx_frame_type == FRAME_TYPE_TT),
        .ch0_frame_data(ch0_rx_data),
        .ch0_frame_last(ch0_rx_last),
        .ch1_vl_id(16'd0),
        .ch1_rx_timestamp({LOCAL_CLOCK_WIDTH{1'b0}}),
        .ch1_frame_valid(1'b0),
        .ch1_frame_data(8'd0),
        .ch1_frame_last(1'b0),
        .merged_vl_id(merged_vl_id),
        .merged_timestamp(merged_timestamp),
        .merged_frame_valid(merged_frame_valid),
        .merged_frame_data(merged_frame_data),
        .merged_frame_last(merged_frame_last),
        .merged_channel(merged_channel)
    );

    sync_diagnostics u_sync_diag (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .sync_state(sync_state_out),
        .sync_state_valid(1'b1),
        .correction_valid(correction_valid),
        .clique_detected(clique_detected),
        .sync_loss_event(sync_loss_event),
        .sync_error_count(sync_error_count),
        .clique_event_count(clique_event_count),
        .sync_loss_count(sync_loss_count),
        .total_corrections(total_corrections)
    );

    error_management u_err_mgr (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .sync_error(1'b0),
        .tt_error(1'b0),
        .rc_error(1'b0),
        .clique_error(clique_detected),
        .channel_error(all_channels_down),
        .irq_out(irq_out),
        .error_status(),
        .error_mask()
    );

    led_status u_led (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .sync_state(sync_state_out),
        .ch0_link_up(ch0_link_up),
        .ch1_link_up(ch1_link_up),
        .error_active(error_active),
        .led_sync(led_sync),
        .led_ch0_link(led_ch0_link),
        .led_ch1_link(led_ch1_link),
        .led_error(led_error)
    );

    assign ch0_tx_data  = 8'd0;
    assign ch0_tx_valid = 1'b0;
    assign ch0_tx_last  = 1'b0;
    assign ch1_tx_data  = 8'd0;
    assign ch1_tx_valid = 1'b0;
    assign ch1_tx_last  = 1'b0;

endmodule
