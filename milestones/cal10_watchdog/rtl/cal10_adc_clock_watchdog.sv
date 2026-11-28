`timescale 1ns/1ps
`default_nettype none
// Standalone candidate. independent_resetn must NOT include the watchdog fault.
// rearm_ps is synchronous to ps_clk. Permit is a request gate, not a reset tree.
module cal10_adc_clock_watchdog #(
    parameter integer DIV_CYCLES = 128,
    parameter integer TIMEOUT_CYCLES = 512,
    parameter integer QUALIFY_EDGES = 3
)(
    input wire adc_clk, ps_clk, independent_resetn, rearm_ps,
    output reg activity_alive_ps,
    output reg fault_latched_ps,
    output reg acquisition_permit_ps
);
    localparam integer DW = (DIV_CYCLES > 1) ? $clog2(DIV_CYCLES) : 1;
    localparam integer TW = (TIMEOUT_CYCLES > 1) ? $clog2(TIMEOUT_CYCLES) : 1;
    localparam integer QW = (QUALIFY_EDGES > 1) ? $clog2(QUALIFY_EDGES+1) : 1;
    (* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [1:0] adc_release, ps_release;
    wire adc_mon_resetn = adc_release[1];
    wire ps_mon_resetn = ps_release[1];
    always @(posedge adc_clk or negedge independent_resetn)
        if (!independent_resetn) adc_release <= 2'b00;
        else adc_release <= {adc_release[0],1'b1};
    always @(posedge ps_clk or negedge independent_resetn)
        if (!independent_resetn) ps_release <= 2'b00;
        else ps_release <= {ps_release[0],1'b1};

    reg [DW-1:0] div_count;
    reg heartbeat;
    always @(posedge adc_clk or negedge adc_mon_resetn) begin
        if (!adc_mon_resetn) begin div_count <= 0; heartbeat <= 0; end
        else if (div_count == DIV_CYCLES-1) begin
            div_count <= 0; heartbeat <= ~heartbeat;
        end else div_count <= div_count + 1'b1;
    end

    (* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg hb_meta, hb_sync;
    always @(posedge ps_clk or negedge ps_mon_resetn) begin
        if (!ps_mon_resetn) begin hb_meta <= 0; hb_sync <= 0; end
        else begin hb_meta <= heartbeat; hb_sync <= hb_meta; end
    end
    reg hb_seen, rearm_prev;
    reg [TW-1:0] quiet_cycles;
    reg [QW-1:0] good_edges;
    wire transition = (hb_sync != hb_seen);
    wire expiry = !transition && (quiet_cycles == TIMEOUT_CYCLES-1);
    always @(posedge ps_clk or negedge ps_mon_resetn) begin
        if (!ps_mon_resetn) begin
            hb_seen <= 0; rearm_prev <= 0; quiet_cycles <= 0; good_edges <= 0;
            activity_alive_ps <= 0; fault_latched_ps <= 0;
            acquisition_permit_ps <= 0;
        end else begin
            rearm_prev <= rearm_ps;
            if (transition) begin
                hb_seen <= hb_sync; quiet_cycles <= 0;
                if (good_edges < QUALIFY_EDGES) good_edges <= good_edges + 1'b1;
                if (good_edges >= QUALIFY_EDGES-1) activity_alive_ps <= 1;
            end else if (expiry) begin
                // Saturate at timeout. A new transition starts a new qualification.
                good_edges <= 0; activity_alive_ps <= 0;
                fault_latched_ps <= 1; acquisition_permit_ps <= 0;
            end else quiet_cycles <= quiet_cycles + 1'b1;
            // Expiry wins over rearm. Require a fresh edge after qualification.
            if (!expiry && activity_alive_ps && rearm_ps && !rearm_prev) begin
                fault_latched_ps <= 0; acquisition_permit_ps <= 1;
            end
        end
    end
endmodule
`default_nettype wire
