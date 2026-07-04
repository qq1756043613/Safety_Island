package si_test_pkg;
  import uvm_pkg::*;
  `include "uvm_macros.svh"

  `include "agent/si_axi_slave_agent/si_cfg_item.sv"
  `include "agent/si_axi_slave_agent/si_axi_slave_sequencer.sv"
  `include "agent/si_axi_slave_agent/si_axi_slave_driver.sv"
  `include "agent/si_axi_slave_agent/si_axi_slave_monitor.sv"
  `include "agent/si_axi_slave_agent/si_axi_slave_agent.sv"
  `include "agent/si_axi_master_agent/si_axi_master_agent.sv"
  `include "env/si_env_config.sv"
  `include "env/si_virtual_sequencer.sv"
  `include "env/si_scoreboard.sv"
  `include "env/si_coverage.sv"
  `include "env/si_env.sv"
  `include "sequence/si_cfg_sequences.sv"
  `include "fault_injection/si_fault_injection.sv"
  `include "test/si_tests.sv"
endpackage
