import tte_defs::*;

module sync_role_config (
    input  wire [1:0]  sync_role,
    output wire        enable_sm,
    output wire        enable_cm,
    output wire        enable_sc
);

    assign enable_sm = (sync_role == SYNC_ROLE_SM);
    assign enable_cm = (sync_role == SYNC_ROLE_CM);
    assign enable_sc = (sync_role == SYNC_ROLE_SC);

endmodule
