import tte_defs::*;

module tte_top (
    input  wire        PL_CLK_50M,
    input  wire        rst_n_raw,

    input  wire [1:0]  dip_switch,

    output wire        led_sync,
    output wire        led_ch0_link,
    output wire        led_ch1_link,
    output wire        led_error,

    input  wire        key1_raw,
    input  wire        key2_raw,
    input  wire        key3_raw,
    input  wire        key4_raw,

    output wire        ch0_rgmii_tx_clk,
    output wire [3:0]  ch0_rgmii_txd,
    output wire        ch0_rgmii_tx_ctl,

    input  wire        ch0_rgmii_rx_clk,
    input  wire [3:0]  ch0_rgmii_rxd,
    input  wire        ch0_rgmii_rx_ctl,

    output wire        ch1_rgmii_tx_clk,
    output wire [3:0]  ch1_rgmii_txd,
    output wire        ch1_rgmii_tx_ctl,

    input  wire        ch1_rgmii_rx_clk,
    input  wire [3:0]  ch1_rgmii_rxd,
    input  wire        ch1_rgmii_rx_ctl,

    output wire        phy_mdc,
    inout  wire        phy_mdio,
    output wire        phy_rst_n,

    output wire        irq_to_ps,

    input  wire [AXI_ADDR_WIDTH-1:0] s_axi_awaddr,
    input  wire [2:0]                s_axi_awprot,
    input  wire                      s_axi_awvalid,
    output wire                      s_axi_awready,
    input  wire [AXI_DATA_WIDTH-1:0] s_axi_wdata,
    input  wire [AXI_DATA_WIDTH/8-1:0] s_axi_wstrb,
    input  wire                      s_axi_wvalid,
    output wire                      s_axi_wready,
    output wire [1:0]                s_axi_bresp,
    output wire                      s_axi_bvalid,
    input  wire                      s_axi_bready,
    input  wire [AXI_ADDR_WIDTH-1:0] s_axi_araddr,
    input  wire [2:0]                s_axi_arprot,
    input  wire                      s_axi_arvalid,
    output wire                      s_axi_arready,
    output wire [AXI_DATA_WIDTH-1:0] s_axi_rdata,
    output wire [1:0]                s_axi_rresp,
    output wire                      s_axi_rvalid,
    input  wire                      s_axi_rready
);

    wire clk_200m, clk_125m, clk_50m_out, clk_25m, mmcm_locked;
    wire rst_n;

    assign rst_n = mmcm_locked;
    assign phy_rst_n = mmcm_locked;

    mmcm_wrapper u_clocking (
        .clk_50m(PL_CLK_50M),
        .rst_n(rst_n_raw),
        .clk_200m(clk_200m),
        .clk_125m(clk_125m),
        .clk_50m_out(clk_50m_out),
        .clk_25m(clk_25m),
        .locked(mmcm_locked)
    );

    wire [1:0]  sync_role;
    wire [7:0]  sync_domain;
    wire [7:0]  sync_priority;
    wire [31:0] integration_period_ns;
    wire [15:0] cluster_cycle_len;
    wire [31:0] precision_window_ns;
    wire [31:0] max_trans_clock_ns;
    wire [3:0]  channel_mask;

    wire [AXI_DATA_WIDTH-1:0] reg_tte_ctrl;
    wire [AXI_DATA_WIDTH-1:0] reg_sync_ctrl;
    wire [AXI_DATA_WIDTH-1:0] reg_sync_role;
    wire [AXI_DATA_WIDTH-1:0] reg_sync_domain;
    wire [AXI_DATA_WIDTH-1:0] reg_sync_priority;
    wire [AXI_DATA_WIDTH-1:0] reg_precision_window;
    wire [AXI_DATA_WIDTH-1:0] reg_max_trans_clock;
    wire [AXI_DATA_WIDTH-1:0] reg_sched_ctrl;
    wire [AXI_DATA_WIDTH-1:0] reg_sched_table_size;
    wire [AXI_DATA_WIDTH-1:0] reg_cluster_cycle_len;
    wire [AXI_DATA_WIDTH-1:0] reg_redund_ctrl;
    wire [AXI_DATA_WIDTH-1:0] reg_channel_mask;

    wire [AXI_DATA_WIDTH-1:0] reg_tte_status;
    wire [AXI_DATA_WIDTH-1:0] reg_sync_status;
    wire [AXI_DATA_WIDTH-1:0] reg_local_clock_hi;
    wire [AXI_DATA_WIDTH-1:0] reg_local_clock_lo;
    wire [AXI_DATA_WIDTH-1:0] reg_clock_correction;
    wire [AXI_DATA_WIDTH-1:0] reg_integration_cycle;
    wire [AXI_DATA_WIDTH-1:0] reg_sched_status;
    wire [AXI_DATA_WIDTH-1:0] reg_redund_status;
    wire [AXI_DATA_WIDTH-1:0] reg_diag_sync_err;
    wire [AXI_DATA_WIDTH-1:0] reg_diag_tt_err;
    wire [AXI_DATA_WIDTH-1:0] reg_diag_rc_err;
    wire [AXI_DATA_WIDTH-1:0] reg_diag_clique;

    assign sync_role           = reg_sync_role[1:0];
    assign sync_domain         = reg_sync_domain[7:0];
    assign sync_priority       = reg_sync_priority[7:0];
    assign integration_period_ns = 32'd1_000_000;
    assign cluster_cycle_len   = reg_cluster_cycle_len[15:0];
    assign precision_window_ns = reg_precision_window;
    assign max_trans_clock_ns  = reg_max_trans_clock;
    assign channel_mask        = reg_channel_mask[3:0];

    wire [LOCAL_CLOCK_WIDTH-1:0] local_clock;
    wire [15:0]                  current_cycle;
    wire [3:0]                   sync_state;
    wire                         sync_stable;

    wire [7:0] ch0_rx_data;
    wire       ch0_rx_valid;
    wire       ch0_rx_last;
    wire       ch0_link_up = 1'b1;

    wire [7:0] ch1_rx_data;
    wire       ch1_rx_valid;
    wire       ch1_rx_last;
    wire       ch1_link_up = 1'b0;

    wire [7:0] ch0_tx_data;
    wire       ch0_tx_valid;
    wire       ch0_tx_last;
    wire       ch0_tx_ready = 1'b1;

    wire [7:0] ch1_tx_data;
    wire       ch1_tx_valid;
    wire       ch1_tx_last;
    wire       ch1_tx_ready = 1'b1;

    wire irq_out;

    pl_tte_engine u_engine (
        .clk_200m(clk_200m),
        .clk_125m(clk_125m),
        .clk_50m(clk_50m_out),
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
        .ch0_tx_ready(ch0_tx_ready),
        .ch1_tx_data(ch1_tx_data),
        .ch1_tx_valid(ch1_tx_valid),
        .ch1_tx_last(ch1_tx_last),
        .ch1_tx_ready(ch1_tx_ready),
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

    assign irq_to_ps = irq_out;

    assign reg_tte_status      = {28'd0, sync_stable, sync_state};
    assign reg_sync_status     = {28'd0, sync_state};
    assign reg_local_clock_hi  = local_clock[63:32];
    assign reg_local_clock_lo  = local_clock[31:0];
    assign reg_clock_correction = 32'd0;
    assign reg_integration_cycle = {16'd0, current_cycle};
    assign reg_sched_status    = 32'd0;
    assign reg_redund_status   = 32'd0;
    assign reg_diag_sync_err   = 32'd0;
    assign reg_diag_tt_err     = 32'd0;
    assign reg_diag_rc_err     = 32'd0;
    assign reg_diag_clique     = 32'd0;

    axi_lite_regs u_axi_regs (
        .clk_200m(clk_200m),
        .rst_n(rst_n),
        .s_axi_awaddr(s_axi_awaddr),
        .s_axi_awprot(s_axi_awprot),
        .s_axi_awvalid(s_axi_awvalid),
        .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata),
        .s_axi_wstrb(s_axi_wstrb),
        .s_axi_wvalid(s_axi_wvalid),
        .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp),
        .s_axi_bvalid(s_axi_bvalid),
        .s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr),
        .s_axi_arprot(s_axi_arprot),
        .s_axi_arvalid(s_axi_arvalid),
        .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata),
        .s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid),
        .s_axi_rready(s_axi_rready),
        .reg_tte_ctrl(reg_tte_ctrl),
        .reg_sync_ctrl(reg_sync_ctrl),
        .reg_sync_role(reg_sync_role),
        .reg_sync_domain(reg_sync_domain),
        .reg_sync_priority(reg_sync_priority),
        .reg_precision_window(reg_precision_window),
        .reg_max_trans_clock(reg_max_trans_clock),
        .reg_sched_ctrl(reg_sched_ctrl),
        .reg_sched_table_size(reg_sched_table_size),
        .reg_cluster_cycle_len(reg_cluster_cycle_len),
        .reg_redund_ctrl(reg_redund_ctrl),
        .reg_channel_mask(reg_channel_mask),
        .reg_tte_status(reg_tte_status),
        .reg_sync_status(reg_sync_status),
        .reg_local_clock_hi(reg_local_clock_hi),
        .reg_local_clock_lo(reg_local_clock_lo),
        .reg_clock_correction(reg_clock_correction),
        .reg_integration_cycle(reg_integration_cycle),
        .reg_sched_status(reg_sched_status),
        .reg_redund_status(reg_redund_status),
        .reg_diag_sync_err(reg_diag_sync_err),
        .reg_diag_tt_err(reg_diag_tt_err),
        .reg_diag_rc_err(reg_diag_rc_err),
        .reg_diag_clique(reg_diag_clique)
    );

endmodule
