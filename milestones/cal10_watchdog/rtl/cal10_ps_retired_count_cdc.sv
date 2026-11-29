// Candidate retirement feedback for the legacy ADC-domain START drain guard.
// Count only accepted sequence-checked PS bank ACKs. Source Gray code is
// registered; no raw binary bus crosses. Physical skew/max-delay and reset
// qualification remain required before production use.
module cal10_ps_retired_count_cdc(
 input wire ps_clk, ps_resetn, ps_online, ack_done, ack_accepted,
 input wire [1:0] published_ps,
 input wire adc_clk, adc_resetn,
 output reg [31:0] retired_ps=0,
 output wire [31:0] retired_adc,
 output wire empty_adc
);
 reg [31:0] gray_ps=0;
 reg empty_ps=0;
 wire [31:0] next_count=retired_ps+32'd1;
 always @(posedge ps_clk) begin
   if(!ps_resetn) begin retired_ps<=0; gray_ps<=0; empty_ps<=0; end
   else begin
     empty_ps<=ps_online && (published_ps==2'b00);
     if(ack_done && ack_accepted) begin
       retired_ps<=next_count;
       gray_ps<=next_count^(next_count>>1);
     end
   end
 end
 (* ASYNC_REG="TRUE" *) reg [31:0] gray_meta=0, gray_sync=0;
 (* ASYNC_REG="TRUE" *) reg [1:0] empty_sync=0;
 always @(posedge adc_clk) begin
   if(!adc_resetn) begin gray_meta<=0; gray_sync<=0; empty_sync<=0; end
   else begin
     gray_meta<=gray_ps; gray_sync<=gray_meta;
     empty_sync<={empty_sync[0],empty_ps};
   end
 end
 function automatic [31:0] gray_to_binary(input [31:0] g);
   integer i;
   begin
     gray_to_binary[31]=g[31];
     for(i=30;i>=0;i=i-1) gray_to_binary[i]=gray_to_binary[i+1]^g[i];
   end
 endfunction
 assign retired_adc=gray_to_binary(gray_sync);
 assign empty_adc=empty_sync[1];
endmodule
