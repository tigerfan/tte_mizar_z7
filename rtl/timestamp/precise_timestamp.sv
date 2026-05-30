import tte_defs::*;

module precise_timestamp #(
    parameter CLK_FREQ = CLK_FREQ_200M
) (
    input  wire        clk_200m,
    input  wire        rst_n,

    input  wire        ts_capture_tx,
    input  wire        ts_capture_rx,

    input  wire [LOCAL_CLOCK_WIDTH-1:0] clock_correction,

    output reg  [LOCAL_CLOCK_WIDTH-1:0] local_clock,
    output reg  [LOCAL_CLOCK_WIDTH-1:0] tx_timestamp,
    output reg  [LOCAL_CLOCK_WIDTH-1:0] rx_timestamp
);

    localparam NS_PER_TICK = NS_PER_TICK_200M;

    reg [LOCAL_CLOCK_WIDTH-1:0] clock_accumulator;
    reg [31:0]                  correction_accumulator;
    reg                         correction_pending;

    always @(posedge clk_200m or negedge rst_n) begin
        if (!rst_n) begin
            local_clock           <= {LOCAL_CLOCK_WIDTH{1'b0}};
            clock_accumulator     <= {LOCAL_CLOCK_WIDTH{1'b0}};
            correction_accumulator <= 32'd0;
            correction_pending    <= 1'b0;
        end else begin
            local_clock <= local_clock + NS_PER_TICK;

            if (clock_correction != {LOCAL_CLOCK_WIDTH{1'b0}} && !correction_pending) begin
                correction_pending <= 1'b1;
                correction_accumulator <= clock_correction[31:0];
            end

            if (correction_pending) begin
                if (correction_accumulator[31]) begin
                    local_clock <= local_clock - NS_PER_TICK;
                    correction_accumulator <= correction_accumulator + 32'd1;
                    if (correction_accumulator + 32'd1 == 32'd0) begin
                        correction_pending <= 1'b0;
                    end
                end else begin
                    local_clock <= local_clock + NS_PER_TICK;
                    correction_accumulator <= correction_accumulator - 32'd1;
                    if (correction_accumulator - 32'd1 == 32'd0) begin
                        correction_pending <= 1'b0;
                    end
                end
            end
        end
    end

    always @(posedge clk_200m) begin
        if (ts_capture_tx) tx_timestamp <= local_clock;
        if (ts_capture_rx) rx_timestamp <= local_clock;
    end

endmodule
