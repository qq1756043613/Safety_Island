# Verification Plan

## Environment

The testbench is UVM/SV and does not use third-party VIP. It contains:

- `si_axi_slave_agent`: active AXI configuration master.
- `si_axi_master_agent`: reactive slave model for each DUT monitor port.
- `si_scoreboard`: configuration/fault-status accounting.
- `si_coverage`: register access coverage.
- `si_fault_injection`: VCS `uvm_hdl_force` based internal fault injection.

## Directed Tests

| Test | Target |
|---|---|
| `si_smoke_test` | Basic configuration and zero-data scan |
| `si_config_test` | CRC rejection followed by valid config |
| `si_normal_op_test` | Enabled 5-master periodic reads |
| `si_timeout_test` | Missing R response sets `fault_detect_o` |
| `si_error_resp_test` | SLVERR response sets `fault_detect_o` |
| `si_stress_test` | Out-of-order and interleaved responses |
| `si_out_of_order_test` | R response ID reordering |
| `si_interleaving_test` | Interleaved R beats |
| `si_parity_error_test` | AoU parity error detection |
| `si_stuckat_campaign` | Permanent internal fault hook |
| `si_transient_campaign` | Transient internal fault hook |

## Acceptance Checks

- No `UVM_FATAL` or unexpected `UVM_ERROR` in regression logs.
- CRC-invalid config writes return AXI SLVERR and set system fault status.
- Timeout, SLVERR, DECERR, and parity errors set `fault_detect_o`.
- Scheduler/datapath TMR mismatch or illegal FSM state sets `safety_island_fault_detect_o`.
- Latent self-test or ECC corrected-error threshold sets `safety_island_latent_fault_detect_o`.

## Running

```bash
cd safety_island/sim
make regression
```

Automated wrapper:

```bash
cd safety_island/scripts
python run_regression.py
python fault_campaign.py
python spfm_lfm_calculator.py
```
