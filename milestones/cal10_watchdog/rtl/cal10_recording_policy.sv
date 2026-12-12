`timescale 1ns/1ps
// Candidate policy only. All inputs synchronous to PS clock; physical qualification external.
// A fault after an accepted watchdog permit requires full peripheral reset.
module cal10_recording_policy(
 input wire ps_clk, ps_resetn,
 input wire alive_ps, fault_ps, permit_ps,
 input wire spi_initialized_ps, pattern_active_ps, normal_ready_ps,
 input wire frontend_online_raw_ps, qualification_req_ps,
 output reg qualification_granted_ps,
 output reg reset_required_ps,
 output wire recording_permit_ps
);
 reg permit_seen, online_seen, req_prev;
 wire revoke = (permit_seen && (fault_ps || !alive_ps || !permit_ps)) ||
               (online_seen && !frontend_online_raw_ps);
 assign recording_permit_ps = ps_resetn && qualification_granted_ps &&
      !reset_required_ps && !revoke && alive_ps && permit_ps && !fault_ps;
 always @(posedge ps_clk) begin
   if (!ps_resetn) begin
     permit_seen <= 0; online_seen <= 0; req_prev <= 1;
     qualification_granted_ps <= 0; reset_required_ps <= 0;
   end else begin
     req_prev <= qualification_req_ps;
     if (permit_ps) permit_seen <= 1;
     if (frontend_online_raw_ps && recording_permit_ps) online_seen <= 1;
     if (revoke) begin
       qualification_granted_ps <= 0; reset_required_ps <= 1;
     end else if (!reset_required_ps && qualification_req_ps && !req_prev &&
                  alive_ps && permit_ps && !fault_ps && spi_initialized_ps &&
                  pattern_active_ps && !normal_ready_ps) begin
       qualification_granted_ps <= 1;
     end
   end
 end
endmodule
