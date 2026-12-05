`timescale 1ns/1ps
// Feasibility candidate only. PS clock must continue during ADC clock loss.
// PS reset/qualification/fault inputs are PS-domain controls. No asynchronous
// reset may reach the BRAM port-A write enable/address/data combinationally.
// The bundled 33-bit mailbox requires explicit physical max-delay review.
module cal10_ps_sink_status_candidate(
 input wire adc_clk, ps_clk, ps_resetn, qualified_ps, fault_ps,
 input wire [31:0] adc_data, input wire adc_valid, adc_last,
 output wire adc_ready,
 input wire status_req, ack_req, ack_bank,
 input wire [31:0] ack_expected_sequence,
 output reg status_valid=0, ack_done=0, ack_accepted=0,
 output reg [1:0] snapshot_ready=0,
 output reg [31:0] snapshot_seq0=0, snapshot_seq1=0, snapshot_completed=0,
 output wire [31:0] bank0_sequence, bank1_sequence, completed_frames,
 output wire [31:0] malformed_frames,
 output wire [31:0] bram_addr, bram_data,
 output wire bram_we, output wire [1:0] published,
 output reg run_q=0, locked_q=0
);
 (* ASYNC_REG="TRUE" *) reg [1:0] src_release=0;
 always @(posedge adc_clk or negedge ps_resetn)
   if(!ps_resetn) src_release<=0; else src_release<={src_release[0],1'b1};
 wire src_resetn=src_release[1];
 (* ASYNC_REG="TRUE" *) reg [1:0] run_sync=0, ack_sync=0;
 reg req=0; reg [32:0] held;
 reg ack_ps=0;
 always @(posedge adc_clk or negedge src_resetn)
   if(!src_resetn) begin run_sync<=0; ack_sync<=0; req<=0; end
   else begin
     run_sync<={run_sync[0],run_q}; ack_sync<={ack_sync[0],ack_ps};
     if(adc_valid && adc_ready) req<=~req;
   end
 // Data must remain stable until the round-trip acknowledgement returns.
 always @(posedge adc_clk) if(adc_valid && adc_ready) held<={adc_last,adc_data};
 assign adc_ready=src_resetn && run_sync[1] && req==ack_sync[1];
 (* ASYNC_REG="TRUE" *) reg [1:0] req_sync=0;
 wire ps_valid=run_q && (req_sync[1]!=ack_ps);
 wire ps_ready, raw_we;
 wire [1:0] ready_raw;
 wire service_online=run_q && qualified_ps && !fault_ps;
 wire ack_valid=service_online && ack_req && ready_raw[ack_bank] &&
    (ack_expected_sequence == (ack_bank ? bank1_sequence : bank0_sequence));
 // PS-local, coherent snapshot and identity-checked ACK completion.
 always @(posedge ps_clk) begin
   status_valid<=0; ack_done<=0; ack_accepted<=0;
   if(!ps_resetn || !service_online) begin
     snapshot_ready<=0; snapshot_seq0<=0; snapshot_seq1<=0; snapshot_completed<=0;
   end else begin
     if(status_req) begin
       snapshot_ready<=ready_raw; snapshot_seq0<=bank0_sequence;
       snapshot_seq1<=bank1_sequence; snapshot_completed<=completed_frames;
       status_valid<=1;
     end
     if(ack_req) begin ack_done<=1; ack_accepted<=ack_valid; end
   end
 end
 always @(posedge ps_clk) begin
   if(!ps_resetn) begin run_q<=0; locked_q<=0; req_sync<=0; ack_ps<=0; end
   else begin
     req_sync<={req_sync[0],req};
     if(run_q && (fault_ps || !qualified_ps)) begin run_q<=0; locked_q<=1; end
     else if(!locked_q && qualified_ps && !fault_ps) run_q<=1;
     if(ps_valid && ps_ready) ack_ps<=req_sync[1];
   end
 end
 vdif_pingpong_frame_sink sink(
 .clk(ps_clk),.rst_n(run_q),.s_axis_tdata(held[31:0]),.s_axis_tvalid(ps_valid),
 .s_axis_tlast(held[32]),.s_axis_tready(ps_ready),.bram_addr(bram_addr),
 .bram_data(bram_data),.bram_we(raw_we),.frame_ready(ready_raw),
 .bank0_sequence(bank0_sequence),.bank1_sequence(bank1_sequence),.sw_ack_valid(ack_valid && run_q),.sw_ack_bank(ack_bank),
 .completed_frames(completed_frames),.malformed_frames(malformed_frames),.blocked_cycles(),.blocked_episodes(),.rejected_acks());
 // Both inputs to this AND are PS-clock synchronous state. Fault cutoff is
 // the registered falling transition of run_q, not the asynchronous event.
 assign bram_we=run_q && raw_we;
 assign published=run_q ? ready_raw : 2'b00;
endmodule
