# CAL10 validation status — 4 December 2026

This is a documentation-only report for the ongoing CAL10 engineering work in PR #10. It does not change the CAL9 production baseline, authorize deployment, or certify hardware.

## Verified simulation evidence

| Regression | Result |
|---|---|
| 9D.6C.5 Fix 2 full-pipeline clock-loss recovery | PASS: three fault cases, four sessions, 3072 verified recovery samples, 792 VDIF words, three unacknowledged-bank START rejections, two successful post-retirement restarts |
| 9D.6C.6 periodic capture | PASS: twelve frames, 12288 verified raw samples, 3168 words, twelve accepted ACKs |
| Period and backpressure | Eight captures spaced exactly 125000 ADC cycles; two intentional skipped windows with both banks occupied; automatic recovery after ACK |
| Final STOP | Started, replayed and both retirement counters all equal 12; empty banks and idle scheduler |
| Evidence integrity | 1192 protected files unchanged; 52 source dependency hashes verified; testbench SHA-256 `7e5e6176d835f66e4f729b00bbd765f76a429823eb1383f0a28860e5019f2453` |

Capture-to-last-transfer interval: 131.248 microseconds in XSim, excluding later commit and software service. Physical frontend and BRAM were modeled. This is not a measured hardware throughput claim.

## Release gates

- Integrate PS-clock sink and retirement CDC in the isolated BD probe; retain existing AXI addresses.
- Audit bundled-data, Gray counter, slot feedback and reset CDC paths; qualify physical constraints.
- Re-synthesize and verify that the eight old REQP-1839 BRAM-control warnings are eliminated, with no new unsafe paths.
- Route, review setup/hold and ADC/SPI timing, qualify timestamp progression and calibration, and obtain explicit board-test approval.

The previous asynchronous write-enable gating solution is not a physically qualified solution. PR #10 remains a draft until the production acceptance gates pass.
