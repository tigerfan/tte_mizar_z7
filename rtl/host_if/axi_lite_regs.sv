import tte_defs::*;

module axi_lite_regs #(
    parameter AXI_ADDR_WIDTH = 16,
    parameter AXI_DATA_WIDTH = 32
) (
    input  wire                          clk_200m,
    input  wire                          rst_n,

    input  wire [AXI_ADDR_WIDTH-1:0]     s_axi_awaddr,
    input  wire [2:0]                    s_axi_awprot,
    input  wire                          s_axi_awvalid,
    output wire                          s_axi_awready,

    input  wire [AXI_DATA_WIDTH-1:0]     s_axi_wdata,
    input  wire [AXI_DATA_WIDTH/8-1:0]   s_axi_wstrb,
    input  wire                          s_axi_wvalid,
    output wire                          s_axi_wready,

    output wire [1:0]                    s_axi_bresp,
    output reg                           s_axi_bvalid,
    input  wire                          s_axi_bready,

    input  wire [AXI_ADDR_WIDTH-1:0]     s_axi_araddr,
    input  wire [2:0]                    s_axi_arprot,
    input  wire                          s_axi_arvalid,
    output wire                          s_axi_arready,

    output reg  [AXI_DATA_WIDTH-1:0]     s_axi_rdata,
    output wire [1:0]                    s_axi_rresp,
    output reg                           s_axi_rvalid,
    input  wire                          s_axi_rready,

    output reg  [AXI_DATA_WIDTH-1:0]     reg_tte_ctrl,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_sync_ctrl,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_sync_role,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_sync_domain,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_sync_priority,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_precision_window,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_max_trans_clock,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_sched_ctrl,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_sched_table_size,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_cluster_cycle_len,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_redund_ctrl,
    output reg  [AXI_DATA_WIDTH-1:0]     reg_channel_mask,

    input  wire [AXI_DATA_WIDTH-1:0]     reg_tte_status,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_sync_status,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_local_clock_hi,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_local_clock_lo,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_clock_correction,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_integration_cycle,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_sched_status,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_redund_status,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_diag_sync_err,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_diag_tt_err,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_diag_rc_err,
    input  wire [AXI_DATA_WIDTH-1:0]     reg_diag_clique
);

    reg [AXI_ADDR_WIDTH-1:0] awaddr_reg;
    reg [AXI_ADDR_WIDTH-1:0] araddr_reg;
    reg                      aw_handshake;
    reg                      ar_handshake;

    assign s_axi_awready = 1'b1;
    assign s_axi_wready  = 1'b1;
    assign s_axi_arready = 1'b1;
    assign s_axi_bresp   = 2'b00;
    assign s_axi_rresp   = 2'b00;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            aw_handshake <= 1'b0;
            awaddr_reg   <= {AXI_ADDR_WIDTH{1'b0}};
            s_axi_bvalid <= 1'b0;
        end else begin
            s_axi_bvalid <= 1'b0;

            if (s_axi_awvalid && s_axi_awready) begin
                awaddr_reg <= s_axi_awaddr;
                aw_handshake <= 1'b1;
            end

            if (s_axi_wvalid && s_axi_wready && aw_handshake) begin
                aw_handshake <= 1'b0;
                s_axi_bvalid <= 1'b1;

                case (awaddr_reg)
                    REG_TTE_CTRL:         reg_tte_ctrl <= s_axi_wdata;
                    REG_SYNC_CTRL:        reg_sync_ctrl <= s_axi_wdata;
                    REG_SYNC_ROLE:        reg_sync_role <= s_axi_wdata;
                    REG_SYNC_DOMAIN:      reg_sync_domain <= s_axi_wdata;
                    REG_SYNC_PRIORITY:    reg_sync_priority <= s_axi_wdata;
                    REG_PRECISION_WINDOW: reg_precision_window <= s_axi_wdata;
                    REG_MAX_TRANS_CLK:    reg_max_trans_clock <= s_axi_wdata;
                    REG_SCHED_CTRL:       reg_sched_ctrl <= s_axi_wdata;
                    REG_SCHED_TABLE_SIZE: reg_sched_table_size <= s_axi_wdata;
                    REG_CLUSTER_CYCLE_LEN: reg_cluster_cycle_len <= s_axi_wdata;
                    REG_REDUND_CTRL:      reg_redund_ctrl <= s_axi_wdata;
                    REG_CHANNEL_MASK:     reg_channel_mask <= s_axi_wdata;
                    default: ;
                endcase
            end
        end
    end

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            ar_handshake <= 1'b0;
            araddr_reg   <= {AXI_ADDR_WIDTH{1'b0}};
            s_axi_rvalid <= 1'b0;
            s_axi_rdata  <= {AXI_DATA_WIDTH{1'b0}};
        end else begin
            s_axi_rvalid <= 1'b0;

            if (s_axi_arvalid && s_axi_arready) begin
                araddr_reg   <= s_axi_araddr;
                ar_handshake <= 1'b1;
            end

            if (ar_handshake && s_axi_rready) begin
                ar_handshake <= 1'b0;
                s_axi_rvalid <= 1'b1;

                case (araddr_reg)
                    REG_TTE_STATUS:       s_axi_rdata <= reg_tte_status;
                    REG_SYNC_STATUS:      s_axi_rdata <= reg_sync_status;
                    REG_LOCAL_CLOCK_HI:   s_axi_rdata <= reg_local_clock_hi;
                    REG_LOCAL_CLOCK_LO:   s_axi_rdata <= reg_local_clock_lo;
                    REG_CLOCK_CORRECTION: s_axi_rdata <= reg_clock_correction;
                    REG_INTEGRATION_CYCLE: s_axi_rdata <= reg_integration_cycle;
                    REG_SCHED_STATUS:     s_axi_rdata <= reg_sched_status;
                    REG_REDUND_STATUS:    s_axi_rdata <= reg_redund_status;
                    REG_DIAG_SYNC_ERR:    s_axi_rdata <= reg_diag_sync_err;
                    REG_DIAG_TT_ERR:      s_axi_rdata <= reg_diag_tt_err;
                    REG_DIAG_RC_ERR:      s_axi_rdata <= reg_diag_rc_err;
                    REG_DIAG_CLIQUE:      s_axi_rdata <= reg_diag_clique;
                    default:              s_axi_rdata <= {AXI_DATA_WIDTH{1'b0}};
                endcase
            end
        end
    end

endmodule
