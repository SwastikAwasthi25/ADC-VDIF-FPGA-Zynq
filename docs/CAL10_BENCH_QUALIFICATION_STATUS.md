# CAL10 bench qualification status — 2026-12-08

This is a sanitized engineering status update, not a production firmware release or scientific qualification report.

| Area | Status |
| --- | --- |
| Integrated implementation | Routed engineering candidate; applied timing constraints met. External interface qualification remains open. |
| Firmware packaging | Offline binary conversion and payload comparison passed. |
| Host recording software | Offline modeled transport, file integrity and failure-handling regressions passed on native ARM. Live MMIO recording remains pending. |
| Bench deployment | Guarded FPGA-manager loading and read-only ABI checks passed; vendor rollback was exercised during deployment-script failures. |
| ADC calibration | Existing acquisition candidate lacks a directly observable calibration verdict. An isolated pattern-checking RTL regression passed. Integration and physical testing remain pending. |

## Release gates

- Integrate the calibration checker and verify reset, CDC and recording-permission behavior.
- Qualify the physical ADC link and external interface timing; do not treat a software attestation as measured calibration.
- Validate actual MMIO acquisition, frame integrity, sustained recording and fault recovery.
- Qualify timestamp synchronization, sampling characteristics and channel coverage before scientific use.

No claim of flight readiness, sustained live recording, absolute UTC synchronization or four-channel hardware qualification is made. No unpublished RTL, lab data, binaries, raw logs or machine-specific paths are included.

Related: #3, #4, #6, #10.

## Routed calibration-enabled candidate

The calibration checker and exit handshake passed modeled control and frame-data regressions. A critical synthesized CDC finding was corrected by registering the fault source in its originating clock domain; the corrected design reported zero critical CDC findings. Placement and routing completed, and the persisted checkpoint was reopened successfully with the applied timing checks passing. Physical calibration, external SPI output timing, live MMIO recording and scientific qualification remain open. This checkpoint is an engineering candidate, not an approved production release.

## First live engineering capture

The calibration-enabled candidate passed physical digital checkerboard qualification and guarded normal-mode transition. A bounded native ARM MMIO bench recording then completed ten VDIF frames at a nominal 100 frames/s cadence with zero skipped windows. All ten acknowledgements, alternating bank ownership, 64-bit relative timestamps, header and CRC checks, and STOP/drain accounting passed. The recording contains 11,040 bytes including diagnostic timestamp metadata. The input was disconnected; this is a functional engineering result, not a measurement of analog fidelity, UTC synchronization, continuous lossless sampling or flight readiness. Known-waveform validation and sustained throughput remain pending.

## Sustained single-channel engineering recording

A bounded nominal 1,000 frames/s hardware run completed successfully. The first longer run stopped on three skipped capture windows; 4,990 saved records remained intact, and two pending bank records were subsequently recovered. An optimized recorder using a bounded RAM ring, independent writer, preallocation and acquisition-thread scheduling then completed a separate nominal 300-second run: 300,000 acknowledged and persisted records, zero new skipped windows, 331,200,000 bytes including diagnostic metadata, and passing full-file CRC/header/cadence checks. Known-tone offset-binary waveform spot checks passed on 60 distributed frames. This is single-channel engineering bench evidence, not continuous lossless raw ADC streaming, absolute amplitude calibration, UTC synchronization, four-channel or flight qualification. No raw recording, unpublished RTL or firmware is included.

## Independent full-recording verification

The transferred 300-second engineering recording was independently checked on a separate computer using a Python verifier and Baseband 4.3.0. All 300,000 records passed sequence, CRC, engineering-header and tick-cadence checks; 300 distributed VDIF headers were additionally parsed with Baseband, and all 307,200,000 payload samples were compared with Baseband decoding. All 300,000 capture windows passed the known-tone waveform acceptance checks, with zero digital rail hits. File SHA-256 matched the source recording. These checks validate the recorded engineering payload under the tested input, not absolute amplitude or clock accuracy. All VDIF headers retain the invalid-data flag pending UTC qualification. The recording uses periodic windows, not gapless sampling; no raw recordings or unpublished implementation files are included.
