# Safety Island Design Specification

## Architecture

`safety_island_top` exposes one AXI configuration Slave and five read-only AXI Master monitor ports. The configuration interface programs read interval, timeout, five base addresses, 64 offsets per base, per-offset mask, burst type, burst length, enable bits, and safety feature enables.

The runtime flow is:

1. `axi_slave_cfg` accepts AXI configuration reads and writes.
2. `cfg_register_file` validates writes with CRC-8 and mirrors accepted words with SEC-DED ECC.
3. `read_scheduler` emits a TMR-protected periodic scan pulse.
4. Five `axi_master_read_engine` instances issue AR requests for enabled offsets.
5. Each read engine accepts out-of-order and interleaved R responses by ID, checks timeout, response, and AoU parity.
6. `data_processor` masks and ORs read data through a TMR accumulator.
7. `fault_detector` classifies system, safety-island, and latent faults.
8. `fault_manager` latches the three public fault outputs until cleared by protected config write.

## Public Interface

- Clock/reset: `clk_i`, synchronous active-low `rst_ni`.
- Config port: 64-bit data, 32-bit address AXI style write/read channels.
- Monitor ports: flattened 5-lane AXI read address and read data channels.
- Fault outputs:
  - `fault_detect_o`: monitored system fault or external bus/config fault.
  - `safety_island_fault_detect_o`: internal island fault.
  - `safety_island_latent_fault_detect_o`: latent fault/self-test indication.

## Register Map

All config words are 64-bit aligned.

| Address | Name | Description |
|---|---|---|
| `0x0000` | CONTROL | bit0 enable, bit1 self-test enable, bit2 parity enable, bit3 clear faults |
| `0x0008` | READ_INTERVAL | scan interval in clock cycles |
| `0x0010` | TIMEOUT | per-read timeout limit |
| `0x0018` | STATUS | latched fault status and ECC counters |
| `0x0020` | ECC_COUNT | corrected ECC read counter |
| `0x0030` | PROTECT | CRC key for the next protected write |
| `0x0100 + m*8` | BASE[m] | bit63 master enable, bits31:0 base address |
| `0x0200 + (m*64+i)*8` | OFFSET[m][i] | bit63 enable, bits41:40 burst, bits35:32 ARLEN, bits31:0 offset |
| `0x1000 + (m*64+i)*8` | MASK[m][i] | 64-bit data mask |

Protected write sequence:

1. Compute CRC-8 over `{target_addr[15:3], write_data[63:0]}` using polynomial `0x07`, initial value `0xff`.
2. Write `PROTECT` with `{40'd0, crc[7:0], 3'd0, target_addr[15:3]}`.
3. Write the target register.

## Safety Mechanisms

- TMR counter in `read_scheduler`.
- TMR accumulator in `data_processor`.
- SEC-DED ECC mirror for configuration words.
- CRC-8 write authorization for configuration updates.
- AXI timeout detection per outstanding slot.
- SLVERR/DECERR response detection.
- AoU parity checking on R channel payload.
- FSM legality check in each read engine.
- PRBS duplicate self-test for latent fault indication.

## AoU

If parity checking is enabled, the connected slave side must drive `m_axi_rparity_i` as even parity of `{RID, RDATA, RRESP, RLAST}`. The Safety Island drives `m_axi_arparity_o` as even parity of `{ARID, ARADDR, ARLEN, ARSIZE, ARBURST}` for downstream checking.
