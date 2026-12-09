# Public reproducibility and verification

## Start with the published source
Clone the repository and inspect the existing CAL9 and CAL10 simulation checkpoints listed in the root README. Use Vivado/Vitis HLS 2025.2 for historical source review. The public tree is not a standalone rebuildable project: withheld third-party dependencies, full project metadata and the latest as-tested firmware are not distributed. Do not program hardware from an unqualified rebuild.

## Understand the latest bench evidence
The C113 test used a nominal 1 MHz, -20 dBm generator setting on one input. C114 used a separate computer and Baseband 4.3.0. The full recording is retained offline; the public report is a summary of operator-executed checks, not a CI result or independently downloadable dataset.

| Check | Expected/observed |
| --- | --- |
| File size | 331,200,000 bytes |
| Records | 300,000 |
| Sequence range | 7043 through 307042 |
| Relative ticks | 125,000 per interval |
| Bank counts | 150,000 each |
| CRC, header, sequence, cadence errors | 0 |
| Baseband header parses | 300 |
| Baseband decoded samples compared | 307,200,000 |
| Known-tone waveform failures | 0 |
| Digital rail hits | 0 |

## Offline analysis method
For an authorized recording, read each 1,104-byte record, verify diagnostic metadata and CRC, then separate the 48-byte prefix from the 1,056-byte VDIF frame. The payload begins at byte 80. Decode each of the 1,024 payload bytes as unsigned minus 128. Compare sequences, bank ownership, timestamps and headers, then check waveform frequency, amplitude and residual. Use Baseband to independently parse distributed headers and decode the payload; do not interpret the intentionally invalid UTC headers as valid stream times. Do not concatenate separate capture windows into a gapless 15.625 MS/s stream.

A minimal synthetic-only decoding example (Python 3, no hardware):
```python
payload = bytes([0, 127, 128, 255])
assert [b - 128 for b in payload] == [-128, -1, 0, 127]
```
This example illustrates encoding only and does not reproduce a hardware qualification.

## Publication and review
No raw laboratory recordings, unpublished source, proprietary IP, bitstreams or checkpoints are included in this update. Request appropriate authorization for access to retained evidence. Do not confuse published earlier source with the later bench firmware. See [contribution rules](../CONTRIBUTING.md) and [current status](CAL10_BENCH_QUALIFICATION_STATUS.md).
