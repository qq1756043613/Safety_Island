# Safety Analysis

## Fault Classification

| Fault source | Detection mechanism | Public output |
|---|---|---|
| Monitored register bit set | Mask + OR accumulation | `fault_detect_o` |
| AXI read timeout | Per-slot timeout counter | `fault_detect_o` |
| AXI SLVERR/DECERR | RRESP checker | `fault_detect_o` |
| Illegal configuration | CRC/config legality checker | `fault_detect_o` |
| R channel parity mismatch | AoU parity checker | `fault_detect_o` |
| Scheduler counter fault | TMR voter mismatch | `safety_island_fault_detect_o` |
| Data accumulator fault | TMR voter mismatch | `safety_island_fault_detect_o` |
| Read-engine FSM fault | FSM checker | `safety_island_fault_detect_o` |
| Config ECC double error | SEC-DED decoder | `safety_island_fault_detect_o` |
| Config ECC corrected threshold | Corrected-error counter | `safety_island_latent_fault_detect_o` |
| Self-test mismatch | PRBS duplicate comparator | `safety_island_latent_fault_detect_o` |

## SPFM/LFM Method

Fault campaign rows are classified as:

- `corrected`: function preserved by protection logic.
- `detected`: fault output asserted before unsafe propagation or within 10 cycles.
- `undetected`: no protection observed.
- `simulation_failed`: campaign infrastructure failed.

The script reports:

```text
SPFM = (single-point corrected + single-point detected) / single-point total
LFM  = (latent corrected + latent detected) / latent total
```

Targets:

- SPFM >= 99%
- LFM >= 90%

The included campaign is a directed starter set. For final competition evidence, expand the injection list to cover representative registers, memories, combinational controls, and IO paths, then regenerate `results/reports/fmeda_report.txt`.

## Assumptions Of Use

- Downstream monitored slaves honor AXI read protocol and drive R parity when parity checking is enabled.
- Configuration writes are performed through the CRC protection sequence.
- Reset is synchronous and held long enough for all TB and RTL state to initialize.
- Fault outputs are latched and must be cleared by protected CONTROL write with bit3 set.
