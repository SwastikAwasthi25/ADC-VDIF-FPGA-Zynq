# CAL10 watchdog candidates — simulation milestone

This directory preserves simulation-tested candidate RTL, not the production block design. CAL10 main remains the baseline. Related tracking: #3 (clock loss), #4 (physical reset), #6 (ADC timing), #7 (third-party rights).

## Evidence (Vivado XSim 2025.2)

| Phase | Result | Scope |
| --- | --- | --- |
| 9D.2 | PASS, 77,860 ns | Standalone heartbeat, five timeout boundaries |
| 9D.4 Fix 4 | PASS, 2,368,800 ns | Four pending mailbox cancellations and fresh frames |
| 9D.5 Fix 1 | PASS, 12,356,120 ns | Six recoveries; three resumed registered writes reproduced |
| 9D.5B | PASS, 12,356,120 ns | Three pending writes suppressed; zero resumed writes |
| 9D.6A | PASS, 12,361,580 ns | Seven AXI rearms, six faults, six fresh frames |
| 9D.6B.2 | PASS, 140,020 ns | Frontend lifecycle; rearm without recalibration reproduced |
| 9D.6B.3 | PASS, 314,320 ns | Reset-required recording lockout |
| 9D.6B.4 | PASS, 208,100 ns | Focused AXI qualification and lockout |

Latest archive review: nine CRC-valid entries, 719 protected manifest entries, all 710 previous entries preserved, six staged source-map hashes match manifest, candidate controller and testbench exact embedded-script bytes match, policy matches previous archive, empty change report.

## Published RTL identity

Git blob IDs:
- cal10_adc_clock_watchdog.sv: 9cb13c9fab6deff7c0174f1c58417a4e302a0970
- cal10_bram_write_isolation.sv: fce7611109065b4e0dc7e5c7d083b63c9ae51e45
- cal10_recording_policy.sv: b269882ebf764be66069e8e2040865591483061c

Latest AXI recording controller and focused testbench are verified in local evidence but not yet included in this initial publication. No third-party SPI source, generated IP, raw data, local paths or bitstreams are published here.

## Proposed ABI

Version 0x00010005. Existing addresses retained. Offsets: 0x068 watchdog status, 0x06c rearm (WDRM), 0x070 fault count, 0x074 recording status, 0x078 qualification attestation (CALQ). Qualification is software attestation, not a measured sampling eye. Full peripheral reset requires discarding outstanding commands and old bank handles.

## Review gates before production integration

- Combined real mailbox/HLS/sink regression with the new authorization policy, including post-fault lockout and new-session frame integrity.
- Check all reset/permit fanouts and avoid self-reset of watchdog or circular readiness dependencies.
- Verify asynchronous assertion and synchronous release; qualify BRAM write enable setup/hold and reset glitches physically.
- Confirm frontend readiness and pattern/normal signals are safely synchronized into PS domain.
- Verify timeout-edge command races, fault counter saturation and session invalidation across peripheral reset.
- Preserve address map and existing HLS synchronous reset path; run synthesis, implementation, CDC and timing audits.
- Physical ADC calibration and hardware signoff remain outstanding. No board programming authorized.

The heartbeat detects activity, not precise frequency, sampling-eye quality or PS-clock failure. Focused 9D.6B.4 uses behavioral physical frontend and inactive mailbox completion inputs; it does not establish combined frame integrity under the new policy.

## Subsequent engineering milestones (2026-11-28–29)

The earlier scalar WE isolation candidate remains historical simulation evidence, **not a physically qualified production solution**.

| Phase | Evidence status | Result |
| --- | --- | --- |
| 9D.6B.5 Fix 1 | Archive reviewed | Combined HLS/capture/mailbox/SPI/AXI regression: six fresh 264-word frames and ACKs, seven authorized sessions, 13 rearms, seven qualification pulses, three suppressed pending writes, zero resumed modeled writes |
| 9D.6B.6 Fix 1 | Archive reviewed | Isolated BD probe: 89 baseline and 91 candidate net groups; existing address map retained |
| 9D.6B.7–8 | Archive reviewed | Generated HDL: 40 groups, 117 endpoints, 19 AXI signals, 57 controller ports; both ADC clock IPs restored, five baseline XDCs and full top selected |
| 9D.6C.1 / 1R | Archive reviewed | Linked synthesis: zero functional black boxes, 6128 LUTs, 8309 FFs, six BRAM tiles, zero DSPs; 24/25 SmartConnect XCI counterparts byte-identical to original baseline, remaining metadata-only difference |
| 9D.6C.2 | Archive reviewed | Direct watchdog/HLS synchronizer chains verified; eight REQP-1839 warnings on VDIF sink BRAM WEA pins |
| 9D.6C.3 Fix 1 | Archive reviewed | PS-clock sink feasibility: three cutoff/recovery scenarios, 792 verified recovery words, one suppressed pending WE |
| 9D.6C.4 | Operator simulation log PASS; archive review pending | Actual watchdog/AXI/SPI integration with synthetic stream: 12 frames, 3168 words, ten accepted ACKs, three authorized sessions, two fault cutoffs, eight launches spaced 1 ms apart; zero post-cutoff writes, 1161 protected files unchanged |

### Physical blocker and revised architecture

The linked synthesized design exposed a LUT AND of synchronous sink WE and asynchronously cleared ADC reset-release state feeding eight WEA pins on two VDIF RAMB36E1 primitives. REQP-1839 flags possible memory corruption. Do not waive it or use the old candidate for board programming. Raw-capture BRAM is a separate control path.

The replacement prototype moves the sink to the independent 50 MHz PS clock, transports held 33-bit data/last across a request/acknowledgement CDC handshake, gates WE with synchronous PS state and services status snapshots and sequence-checked acknowledgements locally. The latest operator log reports 22.32 us for a synthetic frame with ACK and 21.44 us without ACK; this does not measure full ADC/HLS acquisition throughput. One additional write before registered fault cutoff was observed in the mid-frame case; no writes were observed after cutoff in either tested fault case. No claim of instantaneous fault suppression.

Exact pre-synthesis copies of the 25 regenerated XCI files were unavailable; reconciliation is against original CAL10 baseline, not those missing bytes.

### Current release gates

- Independently review 9D.6C.4 archive and preserve exact source/testbench identity before publishing additional RTL.
- Integrate real ADC/HLS capture and scheduler/status lifecycle with PS-domain sink, including backpressure and resets.
- Verify held-data CDC timing, reset/revocation structure, BRAM port ownership and elimination of REQP-1839 in revised synthesized netlist.
- Route and review timing, CDC, I/O constraints, physical calibration and recovery. Existing linked synthesis is not timing signoff (pre-route WNS -0.717 ns, WHS -1.034 ns).
- Keep original production workspace and main unchanged. Draft PR only; no bitstream or board programming authorization.

## Full-pipeline periodic acquisition milestone (2026-12-04)

9D.6C.5 Fix 2: three modeled clock-loss recoveries with actual capture, decimation, HLS and scheduler RTL, PS-domain sink, 3072 verified recovery samples, 792 VDIF words, three unacknowledged-bank START rejections, two post-retirement restart acceptances, zero post-cutoff writes. Retirement feedback source: 4ef2d3c.

9D.6C.6 independently reviewed archive: 1192 protected files, zero changes, 52 source-map hashes matched, 45750-byte testbench SHA-256 7e5e6176d835f66e4f729b00bbd765f76a429823eb1383f0a28860e5019f2453. XSim PASS at 14,199,060 ns. Twelve verified frames, 12288 raw samples, 3168 VDIF words and twelve ACKs; eight consecutive captures spaced 125000 ADC cycles, two intentional skipped windows while both banks occupied, automatic resumption and clean STOP with started/replayed/retired counters all 12. Capture-to-last-transfer interval 131.248 us, excluding subsequent commit and software service. Physical frontend and memory modeled. Full timestamp progression, revised BD and CDC constraints, synthesis REQP-1839 audit, routing, calibration and hardware qualification remain pending. Not a production release.

## 2026-12-05 BD integration and generated-output reconciliation

9D.6C.7 wrapper compilation/elaboration and Vivado BD validation passed; saved candidate scalar connectivity exactly matches 78 intended groups (91 before), six interface groups and address map retained, BRAM stored parameters unchanged. Strict preservation guard stopped on 81 generated-tree changes and restored original XPR/BD metadata. Independent 9D.6C.7R Fix 1 archive audit: 110 outer and 21 nested entries CRC-valid; all 1200 historical states reconcile, 1192 earlier hashes retained, 25 modified XCI files and 56 missing generated products, zero changes outside generated tree. All 25 current bytes and 80 baseline counterparts match archived hashes. 78 exact pre-change counterparts plus one exact MMU XCI recovered from earlier reconciliation evidence; two obsolete/replaced wrapper pre-images unavailable. XCI differences versus baseline consist of hierarchy names/checksums and MMU default-value provenance metadata, not changed parameter values. Saved candidate metadata is available; recovery will adopt exact archived XPR/BD and regenerate synthesis HDL in the existing isolated probe rather than restore a mixed generation. No synthesis run or physical qualification yet. REQP-1839 remains an open release gate.

## 2026-12-05 revised synthesis source closure

9D.6C.8 Fix 1 archive independently checked: all 25 entries CRC-valid; 1200 historical entries agree with preceding candidate-generation state, 241 generated entries unchanged, before/after BD byte-identical. Refreshed source enumeration contains 45 entries, 24 unlocked IPs, top design_1_wrapper, target xc7z020clg400-1. Semantic XPR comparison ignoring file order and AutoDisabled attributes is identical. Three PS-sink source files become active; four obsolete isolation/controller/sink/slot sources become inactive. Existing run definitions and constraint registrations unchanged. Prior BD-dependent OOC checkpoints were invalidated by generated-product changes despite old completed run status; new controller OOC registration is pending. Next guarded synthesis will preserve two tracked pre-existing checkpoint bytes, reset BD-dependent OOC/top runs, check the 19 expected OOC runs and retain the two current ADC clock-wizard DCPs if unchanged. Linked checkpoint, BRAM control-cone, REQP-1839 and CDC reports required. Actual synthesis execution and new CDC constraints remain pending; no implementation or hardware authorization.

## 2026-12-05 revised linked netlist: REQP-1839 eliminated

Independent C9 Fix 2 archive inspection: 36 CRC-valid entries, identical before/after 1200-entry historical and 356-entry generated manifests; zero unexpected changes. Linked synthesized DCP reported SHA-256 82161A463692F66587359D97BF556380FD518B10D43B5C60FB589D4797C2FC88 (checkpoint bytes not included in archive). Zero functional black boxes; debug hub remains. Dedicated REQP-1839 and default synthesis DRC both report zero violations. Both VDIF RAMB36E1 primitives use clk_fpga_0 for both ports; all eight WEA inputs have only the PS-clock FDRE bram_we_reg and run_q_reg as sequential startpoints, replacing the earlier async ADC-reset-dependent gate. Utilization 6189 LUTs, 8459 registers, six BRAM tiles, zero DSPs. Pre-route WNS -1.749 ns, WHS -1.044 ns; 42 setup and 48 hold failing endpoints. CDC report contains 366 rows, including 301 existing datapath-only paths, 45 new held-data paths without exceptions (32 data, 13 TLAST-related), one 32-bit Gray crossing, three CDC-10 and two CDC-11 findings. Trial constraints and structural endpoint verification remain pending; slot-free combinational CDC, reset release, debug timing coverage and four SPI output delays require review. No routing or hardware signoff. Draft remains unmerged.

## 2026-12-05 C10 endpoint-specific CDC timing trial

Independent inspection of the 17-entry CRC-valid C10 archive: 45 held-data endpoint pairs exactly match fanout, zero unclassified endpoints; 32 direct two-stage Gray synchronizer chains; 77 unique targeted 6 ns datapath-only timing requirements, zero failing paths. Worst held-data slack +4.256 ns; Gray-path slack +4.968 ns; Gray bus-skew 0.697 ns against 6 ns, margin +5.303 ns. Dedicated REQP-1839 remains zero. Overall pre-route WNS/WHS unchanged at -1.749/-1.044 ns; setup failing endpoints 42, hold failing endpoints reduced 48 to 16. CDC counts unchanged: 45 CDC-1, 301 CDC-15, 14 CDC-3, one CDC-6, three CDC-10, two CDC-11. Of 45 new held-data entries, 41 are CDC-15 and four CDC-1; all now have datapath-only exceptions, as does Gray crossing. Remaining five critical structural findings: combinational slot-free crossing, two cross-domain reset fanout findings, and two combinational domain reset crossings. No permanent constraints or physical signoff. Trial XDC not promoted to production; exact endpoint and reset-cone review next.

## 2026-12-05 C15 revised linked reset and slot-free structures

C15S Fix 5 independent archive audit: 35 CRC-valid entries, all 1200 historical states reconciled against Fix 4 (normalizing Windows path separators/case), sole delta is top synthesized DCP; all 356 generated hashes and XPR/BD bytes unchanged. Fifteen registered synthesis runs report Complete/current. Linked checkpoint inventory reports 4,645,474 bytes, SHA-256 AF9F01652078926D6A3C90C83B9C55BA8347122F27999A7E35ED467A147AA6FB (checkpoint bytes not included). Zero functional black boxes; both dedicated REQP-1839 and default synthesis DRC report zero checks found. Both VDIF memory ports remain PS-clocked; all eight WEA fan-in startpoints remain PS-clock FDRE logic. CDC report retains 366 entries: 45 CDC-1, 301 CDC-15, 15 CDC-3, 1 CDC-6, 2 CDC-9, 2 CDC-11, zero CDC-10. The former three CDC-10 findings are absent; slot-free uses a registered PS source to a two-stage ADC synchronizer, and common reset uses a registered PS source to independent release chains. Two remaining CDC-11 findings are independent watchdog/mailbox async-reset fanout; not waived or physically qualified. The 301 existing constrained pairs and 45 held-data pairs exactly match C9 report endpoints. Utilization 6191 LUTs, 8463 registers, six BRAM tiles; pre-route WNS -1.749 ns, WHS -1.044 ns, 34 setup/48 hold failing endpoints. C16 checkpoint-only requalification prepared for 45 held and 32 Gray paths plus focused reset-chain inventory; no routing or board signoff. Paired C13 RTL publication remains pending; documentation commit only.

## 2026-12-05 C17 engineering routed timing trial

Independent audit of the 31-entry CRC-valid C17 Fix 1 report archive: routed STA WNS +0.441 ns, WHS +0.053 ns, WPWS +0.264 ns; zero setup/hold/pulse-width failing endpoints under current constraints. All 12,309 routable nets routed; no routing errors. All 77 trial paths meet 6 ns limits (worst held-data slack +3.009 ns, Gray +4.478 ns); Gray bus skew 0.973 ns, margin +5.027 ns. No-clock pins and unconstrained internal endpoints both zero after debug-hub insertion. Dedicated REQP-1839 report zero; four default DRC warnings in debug hub. Reset inventory 1,568 reported max/min checks MET, not an asynchronous release proof. Remaining: 39 CDC-1 datapath-only entries, two CDC-11 reset fanout findings, four critical clock-relationship methodology warnings, four missing SPI output delays. Clock interaction still reports ADC/PS timed unsafe. No bitstream, board programming or hardware signoff. Routed checkpoint reported SHA-256 82ACDFC8CC2E3AFB6A3CAB9919CC128C6A00A158781F322DF79D9AC86256FF53 (6,981,501 bytes; checkpoint not included in report archive). Next read-only evidence stage checks post-optimization BRAM controls, remaining reported datapath pairs, bounded interclock path inventory and SPI output cones. No raw lab evidence or third-party RTL published.
