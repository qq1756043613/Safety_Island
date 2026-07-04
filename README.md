# Safety Island

符合汽车电子功能安全要求的 AXI Safety Island 参考实现。工程按竞赛完整包组织，包含 RTL、UVM/SV 验证环境、VCS 仿真脚本、故障注入脚本和安全分析文档。

## What Is Implemented

- 1 路 64-bit/32-bit AXI 配置 Slave 接口。
- 5 路 64-bit/32-bit AXI read-only Master 监控接口。
- 周期读取 5 组外部安全寄存器，每组最多 64 个 offset。
- 读回数据按 mask 过滤后进行 bitwise OR，OR 结果非零时置位 `fault_detect_o`。
- `safety_island_fault_detect_o` 覆盖 TMR mismatch、FSM illegal、配置 ECC uncorrectable 等安全岛自身故障。
- `safety_island_latent_fault_detect_o` 覆盖 PRBS 自检和 ECC corrected-error 阈值。
- 支持 outstanding、out-of-order R response、R channel interleaving、OKAY/SLVERR/DECERR、INCR/WRAP burst，最大 burst length 16。
- 配置写保护使用 CRC-8 key，配置存储镜像使用 SEC-DED ECC。

## Relation To `../safeland`

`../safeland` 是 3 master / 4 slave AXI interconnect 参考工程，本工程不是在其上改名或改造。这里仅参考了它的目录组织、扁平化 AXI 端口风格、UVM agent 形式和 ECC/FIFO 设计习惯。Safety Island 的顶层架构、配置空间、周期读调度、故障检测和安全分析均为独立实现。

## Directory

```text
safety_island/
  rtl/       synthesizable SystemVerilog RTL
  tb/        UVM/SV verification environment
  sim/       VCS Makefile and filelists
  scripts/   regression, fault campaign, SPFM/LFM scripts
  doc/       design, verification, and safety-analysis docs
  results/   generated reports
```

## Quick Start

Target simulator: Synopsys VCS with UVM 1.2.

```bash
cd safety_island/sim
make compile
make smoke
make regression
```

Useful single tests:

```bash
make config
make normal
make timeout
make error
make stress
make ooo
make interleaving
make parity
make stuckat
make transient
```

Safety scripts:

```bash
cd safety_island/scripts
python run_regression.py
python fault_campaign.py
python spfm_lfm_calculator.py
```

## Local Environment Note

The development machine used for this handoff did not expose VCS, Verilator, Icarus Verilog, GNU Make, or Perl on `PATH`; only Python was detected. The RTL/TB package is therefore delivered with static checks and VCS-oriented scripts. Final sign-off should be run in the intended VCS environment.

## Acceptance Targets

- Directed regression completes with no UVM fatal/error.
- External timeout or AXI error response sets `fault_detect_o`.
- Internal injected permanent/transient fault is corrected or detected within 10 cycles or before propagation to output.
- Full campaign report demonstrates SPFM >= 99% and LFM >= 90%.
