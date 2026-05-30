package tte_defs;

    localparam CLK_FREQ_200M   = 200000000;
    localparam CLK_FREQ_125M   = 125000000;
    localparam CLK_FREQ_50M    = 50000000;
    localparam NS_PER_TICK_200M = 5;

    localparam LOCAL_CLOCK_WIDTH = 64;
    localparam TC_WIDTH          = 32;
    localparam VL_ID_WIDTH       = 16;
    localparam INTEGRATION_CYCLE_WIDTH = 16;

    localparam SYNC_ROLE_SM = 2'b01;
    localparam SYNC_ROLE_CM = 2'b10;
    localparam SYNC_ROLE_SC = 2'b11;

    localparam MAX_SM_COUNT = 8;

    localparam PCF_TYPE_INTEGRATE       = 3'b000;
    localparam PCF_TYPE_INTEGRATE_P     = 3'b001;
    localparam PCF_TYPE_COLD_START      = 3'b010;
    localparam PCF_TYPE_COLD_START_P    = 3'b011;
    localparam PCF_TYPE_ASYNC           = 3'b100;
    localparam PCF_TYPE_ASYNC_P         = 3'b101;

    localparam SYNC_STATE_OFF       = 4'd0;
    localparam SYNC_STATE_INIT      = 4'd1;
    localparam SYNC_STATE_INTEGRATE = 4'd2;
    localparam SYNC_STATE_TENTATIVE = 4'd3;
    localparam SYNC_STATE_STABLE    = 4'd4;

    localparam FRAME_TYPE_TT = 2'b00;
    localparam FRAME_TYPE_RC = 2'b01;
    localparam FRAME_TYPE_BE = 2'b10;
    localparam FRAME_TYPE_PCF = 2'b11;

    localparam CT_MARKER_TT  = 16'hAB_AD;
    localparam CT_MARKER_RC  = 16'hAB_AE;
    localparam CT_MARKER_PCF = 16'h89_1D;

    localparam MAC_DST_PCF = 48'h91_00_00_00_01_00;

    localparam MAX_VL_COUNT = 32;

    localparam AXI_DATA_WIDTH = 32;
    localparam AXI_ADDR_WIDTH = 16;

    localparam REG_TTE_CTRL          = 16'h0000;
    localparam REG_TTE_STATUS        = 16'h0004;
    localparam REG_SYNC_CTRL         = 16'h0008;
    localparam REG_SYNC_STATUS       = 16'h000C;
    localparam REG_SYNC_ROLE         = 16'h0010;
    localparam REG_SYNC_DOMAIN       = 16'h0014;
    localparam REG_SYNC_PRIORITY     = 16'h0018;
    localparam REG_INTEGRATION_CYCLE = 16'h001C;
    localparam REG_LOCAL_CLOCK_HI    = 16'h0020;
    localparam REG_LOCAL_CLOCK_LO    = 16'h0024;
    localparam REG_CLOCK_CORRECTION  = 16'h0028;
    localparam REG_PRECISION_WINDOW  = 16'h002C;
    localparam REG_MAX_TRANS_CLK     = 16'h0030;
    localparam REG_SCHED_CTRL        = 16'h0040;
    localparam REG_SCHED_STATUS      = 16'h0044;
    localparam REG_SCHED_TABLE_BASE  = 16'h0048;
    localparam REG_SCHED_TABLE_SIZE  = 16'h004C;
    localparam REG_CLUSTER_CYCLE_LEN = 16'h0050;
    localparam REG_REDUND_CTRL       = 16'h0060;
    localparam REG_REDUND_STATUS     = 16'h0064;
    localparam REG_CHANNEL_MASK      = 16'h0068;
    localparam REG_DIAG_SYNC_ERR     = 16'h0080;
    localparam REG_DIAG_TT_ERR       = 16'h0084;
    localparam REG_DIAG_RC_ERR       = 16'h0088;
    localparam REG_DIAG_CLIQUE       = 16'h008C;

endpackage
