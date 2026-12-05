`timescale 1ns / 1ps
// Candidate only; PS-clock sink and retirement feedback. Existing AXI metadata retained.
module cal10_ps_sink_bd_ref (
 (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 s_axi_aclk CLK" *)
 (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME s_axi_aclk, ASSOCIATED_BUSIF S_AXI, ASSOCIATED_RESET rst_n" *)
 input wire s_axi_aclk,
 (* X_INTERFACE_INFO = "xilinx.com:signal:reset:1.0 rst_n RST" *)
 (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME rst_n, POLARITY ACTIVE_LOW" *)
 input wire rst_n,
 input wire frontend_online, // raw link online, before policy gate
 (* X_INTERFACE_INFO = "xilinx.com:signal:clock:1.0 adc_clk CLK" *)
 (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME adc_clk, FREQ_HZ 125000000" *)
 input wire adc_clk,
 input wire raw_frontend_ready,
 input wire adc_control_resetn,
 input wire [31:0] packet_data, input wire packet_valid, packet_last,
 output wire packet_ready,
 output wire [31:0] bram_addr_ps, bram_data_ps,
 output wire bram_we_ps,
 output wire gated_frontend_ready,
 output wire slot_free_adc,
 output wire [31:0] retired_adc,
 output wire [1:0] legacy_frame_ready_adc,
 output wire [31:0] legacy_zero32,
 output wire legacy_zero1,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWADDR" *)
 (* X_INTERFACE_PARAMETER = "XIL_INTERFACENAME S_AXI, PROTOCOL AXI4LITE, DATA_WIDTH 32, ADDR_WIDTH 12, READ_WRITE_MODE READ_WRITE" *)
 input wire [11:0] s_axi_awaddr,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWPROT" *) input wire [2:0] s_axi_awprot, // intentionally ignored by this read/write-only register core
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWVALID" *) input wire s_axi_awvalid,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI AWREADY" *) output wire s_axi_awready,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WDATA" *) input wire [31:0] s_axi_wdata,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WSTRB" *) input wire [3:0] s_axi_wstrb,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WVALID" *) input wire s_axi_wvalid,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI WREADY" *) output wire s_axi_wready,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI BRESP" *) output wire [1:0] s_axi_bresp,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI BVALID" *) output wire s_axi_bvalid,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI BREADY" *) input wire s_axi_bready,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARADDR" *) input wire [11:0] s_axi_araddr,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARPROT" *) input wire [2:0] s_axi_arprot, // intentionally ignored by this read/write-only register core
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARVALID" *) input wire s_axi_arvalid,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI ARREADY" *) output wire s_axi_arready,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RDATA" *) output wire [31:0] s_axi_rdata,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RRESP" *) output wire [1:0] s_axi_rresp,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RVALID" *) output wire s_axi_rvalid,
 (* X_INTERFACE_INFO = "xilinx.com:interface:aximm:1.0 S_AXI RREADY" *) input wire s_axi_rready,
 output wire ps_status_req, input wire ps_status_busy,
 input wire scheduler_status_valid,

 input wire [31:0] ps_captures_started,
 input wire [31:0] ps_captures_replayed,
 input wire [31:0] ps_skipped_windows,
 input wire ps_scheduler_idle,

 input wire ps_active_run,
 input wire [31:0] ps_active_period,

 output wire ps_capture_req,
 output wire ps_capture_enable,
 output wire [31:0] ps_capture_period,

 input wire ps_capture_busy,
 input wire ps_capture_done,
 input wire ps_capture_accepted,
 output wire cal_exit_req_ps, input wire spi_initialized_ps,
 input wire pattern_active_ps, input wire normal_ready_ps
);
 wire activity_alive, fault_latched, acquisition_permit;
 wire qualification_req, qualification_granted, reset_required, recording_permit, rearm;
 assign gated_frontend_ready = raw_frontend_ready & recording_permit;
 cal10_adc_clock_watchdog u_adc_watchdog (
   .adc_clk(adc_clk), .ps_clk(s_axi_aclk), .independent_resetn(rst_n), .rearm_ps(rearm),
   .activity_alive_ps(activity_alive), .fault_latched_ps(fault_latched), .acquisition_permit_ps(acquisition_permit));
 cal10_recording_policy u_recording_policy (
   .ps_clk(s_axi_aclk), .ps_resetn(rst_n), .alive_ps(activity_alive), .fault_ps(fault_latched), .permit_ps(acquisition_permit),
   .spi_initialized_ps(spi_initialized_ps), .pattern_active_ps(pattern_active_ps), .normal_ready_ps(normal_ready_ps),
   .frontend_online_raw_ps(frontend_online), .qualification_req_ps(qualification_req),
   .qualification_granted_ps(qualification_granted), .reset_required_ps(reset_required), .recording_permit_ps(recording_permit));
 wire sink_run, sink_locked, banks_empty_adc;
 wire [1:0] published_ps, ps_frame_ready;
 wire [31:0] ps_bank0_sequence, ps_bank1_sequence, ps_completed_frames;
 wire ps_status_valid, ps_ack_req, ps_ack_bank, ps_ack_done, ps_ack_accepted;
 wire [31:0] ps_ack_expected_sequence;
 wire ps_ack_busy = 1'b0;
 cal10_slot_free_cdc u_slot_free (
   .ps_clk(s_axi_aclk), .ps_resetn(rst_n),
   .sink_run(sink_run), .published_ps(published_ps),
   .adc_clk(adc_clk), .adc_resetn(adc_control_resetn),
   .slot_free_adc(slot_free_adc));
 assign legacy_frame_ready_adc=banks_empty_adc ? 2'b00 : 2'b01;
 assign legacy_zero32=32'b0;
 assign legacy_zero1=1'b0;
 cal10_ps_sink_status_candidate u_ps_sink (
   .adc_clk(adc_clk),.ps_clk(s_axi_aclk),.ps_resetn(rst_n),
   .qualified_ps(frontend_online && recording_permit),.fault_ps(fault_latched),
   .adc_data(packet_data),.adc_valid(packet_valid),.adc_last(packet_last),.adc_ready(packet_ready),
   .status_req(scheduler_status_valid),.ack_req(ps_ack_req),.ack_bank(ps_ack_bank),
   .ack_expected_sequence(ps_ack_expected_sequence),.status_valid(ps_status_valid),
   .ack_done(ps_ack_done),.ack_accepted(ps_ack_accepted),.snapshot_ready(ps_frame_ready),
   .snapshot_seq0(ps_bank0_sequence),.snapshot_seq1(ps_bank1_sequence),.snapshot_completed(ps_completed_frames),
   .bank0_sequence(),.bank1_sequence(),.completed_frames(),.malformed_frames(),
   .bram_addr(bram_addr_ps),.bram_data(bram_data_ps),.bram_we(bram_we_ps),
   .published(published_ps),.run_q(sink_run),.locked_q(sink_locked));
 cal10_ps_retired_count_cdc u_retired_feedback (
   .ps_clk(s_axi_aclk),.ps_resetn(rst_n),.ps_online(sink_run),
   .ack_done(ps_ack_done),.ack_accepted(ps_ack_accepted),.published_ps(published_ps),
   .adc_clk(adc_clk),.adc_resetn(adc_control_resetn),.retired_ps(),
   .retired_adc(retired_adc),.empty_adc(banks_empty_adc));
 cal10_ps_axil_recording_epoch u_epoch_core (
 .qualification_req_ps(qualification_req), .qualification_granted_ps(qualification_granted),
 .reset_required_ps(reset_required), .recording_permit_ps(recording_permit),
 .watchdog_alive_ps(activity_alive), .watchdog_fault_ps(fault_latched), .watchdog_permit_ps(acquisition_permit), .watchdog_rearm_ps(rearm),
 .s_axi_aclk(s_axi_aclk),.rst_n(rst_n),.frontend_online(frontend_online & recording_permit & sink_run),
 .s_axi_awaddr(s_axi_awaddr),.s_axi_awvalid(s_axi_awvalid),.s_axi_awready(s_axi_awready),
 .s_axi_wdata(s_axi_wdata),.s_axi_wstrb(s_axi_wstrb),.s_axi_wvalid(s_axi_wvalid),
 .s_axi_wready(s_axi_wready),.s_axi_bresp(s_axi_bresp),.s_axi_bvalid(s_axi_bvalid),
 .s_axi_bready(s_axi_bready),.s_axi_araddr(s_axi_araddr),
 .s_axi_arvalid(s_axi_arvalid),.s_axi_arready(s_axi_arready),
 .s_axi_rdata(s_axi_rdata),.s_axi_rresp(s_axi_rresp),.s_axi_rvalid(s_axi_rvalid),
 .s_axi_rready(s_axi_rready),
 .ps_status_req(ps_status_req),.ps_status_busy(ps_status_busy),
 .ps_status_valid(ps_status_valid),.ps_frame_ready(ps_frame_ready),
 .ps_bank0_sequence(ps_bank0_sequence),.ps_bank1_sequence(ps_bank1_sequence),
 .ps_completed_frames(ps_completed_frames),

 .ps_captures_started(ps_captures_started),
 .ps_captures_replayed(ps_captures_replayed),
 .ps_skipped_windows(ps_skipped_windows),
 .ps_scheduler_idle(ps_scheduler_idle),

 .ps_active_run(ps_active_run),
 .ps_active_period(ps_active_period),

 .ps_capture_req(ps_capture_req),
 .ps_capture_enable(ps_capture_enable),
 .ps_capture_period(ps_capture_period),

 .ps_capture_busy(ps_capture_busy),
 .ps_capture_done(ps_capture_done),
 .ps_capture_accepted(ps_capture_accepted),.ps_ack_req(ps_ack_req),
 .ps_ack_bank(ps_ack_bank),.ps_ack_expected_sequence(ps_ack_expected_sequence),
 .ps_ack_busy(ps_ack_busy),.ps_ack_done(ps_ack_done),.ps_ack_accepted(ps_ack_accepted),
 .cal_exit_req_ps(cal_exit_req_ps),.spi_initialized_ps(spi_initialized_ps),
 .pattern_active_ps(pattern_active_ps),.normal_ready_ps(normal_ready_ps)
 );
endmodule

// Candidate: register the slot hint before crossing to ADC.
// The hint is advisory and delayed; the sink's AXIS ready remains authoritative.
module cal10_slot_free_cdc (
 input wire ps_clk, ps_resetn, sink_run,
 input wire [1:0] published_ps,
 input wire adc_clk, adc_resetn,
 output wire slot_free_adc
);
 reg slot_free_ps_q = 1'b0;
 always @(posedge ps_clk) begin
   if (!ps_resetn) slot_free_ps_q <= 1'b0;
   else slot_free_ps_q <= sink_run && (published_ps != 2'b11);
 end
 (* ASYNC_REG="TRUE", SHREG_EXTRACT="NO" *) reg [1:0] slot_free_sync=0;
 always @(posedge adc_clk) begin
   if (!adc_resetn) slot_free_sync<=0;
   else slot_free_sync<={slot_free_sync[0],slot_free_ps_q};
 end
 assign slot_free_adc=slot_free_sync[1];
endmodule
