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
