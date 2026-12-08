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
