# CAL10 architecture: from analog input to verified file

## Purpose and scope
This project develops a data acquisition component for lightning-localization instrumentation. It captures and records signals; it does not itself calculate lightning locations. The latest bench evidence is for one channel and a known sine input.

## Data path
```mermaid
flowchart LR
 A["ADC 125 MS/s, 14 bit"] --> B["D8 selection"] --> C["1024 x 14 bit buffer"] --> D["8-bit conversion"] --> E["VDIF frame"] --> F["Two BRAM banks"] --> G["ARM MMIO"] --> H["RAM ring"] --> I["File"]
 G -->|ACK| F
```

1. The DDR input interface reconstructs 14-bit samples using both clock edges. Input delays and an alternating digital checkerboard test qualify the frontend at the tested setting. This is not a complete timing-eye or analog calibration.
2. D8 retains every eighth sample, without changing the ADC clock. It is sample selection, not an anti-aliasing FIR. Nominal retained sample interval is 64 ns; bandwidth above the 7.8125 MHz Nyquist limit can alias.
3. A capture buffer holds 1,024 14-bit samples. Replay retains the upper eight bits; the serialized payload is offset binary. Decode unsigned bytes by subtracting 128.
4. A relative 64-bit ADC-clock time tag accompanies the capture. A 32-byte VDIF engineering header precedes 1,024 sample bytes. Absolute UTC is not qualified; the invalid-data flag is intentional.
5. Two frame banks prevent overwrite of published frames until an appropriate sequence/bank/epoch acknowledgement. ARM accesses memory and control through AXI. The current recorder uses MMIO, not DMA.
6. The acquisition thread stages a verified record in an 8,192-slot RAM ring and acknowledges the bank. A separate writer drains the ring to storage. ACK means safely staged, not power-loss durable; final synchronization and readback are required.

## Rates and formats
| Quantity | Value |
| --- | ---: |
| Nominal input sample rate | 125 MS/s |
| Burst sample rate | 15.625 MS/s |
| Nominal capture window | 65.536 us |
| Period | 1 ms |
| Duty cycle | 6.5536% |
| Average retained samples/s | 1,024,000 |
| VDIF frame | 1,056 bytes |
| Stored record | 1,104 bytes (48-byte diagnostic prefix + VDIF) |
| Nominal stored throughput | 1.104 MB/s |

The gaps between capture windows are intentional. Zero skipped windows means all scheduled windows were captured, not continuous sampling.

## Engineering challenges
- A critical CDC finding was corrected by registering the source fault before synchronization. Applied routed timing checks passed; external interface qualification remains open.
- An initially distorted waveform was traced to signed-byte decoding of offset-binary payload. Correct decoding recovered the known tone.
- The first sustained recorder stopped after three skipped windows. A separate writer, RAM ring, file preallocation, scheduling and CRC improvements enabled a separate 300-second run with zero new skips. Individual latency causes were not isolated.

## Evidence and scope
See [bench results](CAL10_BENCH_QUALIFICATION_STATUS.md) and [reproducibility guide](CAL10_REPRODUCIBILITY.md). Public RTL snapshots are earlier checkpoints, not the exact latest firmware. GPS/PPS and UTC header work await supervisor direction; no flight or full scientific qualification is claimed.
