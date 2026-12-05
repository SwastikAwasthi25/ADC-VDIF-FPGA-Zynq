`timescale 1ns/1ps
// Simulation candidate: isolate the scalar Port-A write enable BEFORE replication.
// ADC reset asserts even without ADC clock; release is synchronized in ADC domain.
// No change to BRAM ENA, address, data, clock, or sink state. Physical timing pending.
module cal10_bram_write_isolation (
    input wire adc_control_resetn,
    input wire raw_bram_we,
    output wire isolated_bram_we
);
    assign isolated_bram_we = adc_control_resetn & raw_bram_we;
endmodule
