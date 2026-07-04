module fault_detector #(
  parameter int MASTER_NUM = safety_island_pkg::SI_MASTER_NUM
) (
  input  logic monitor_fault_i,
  input  logic illegal_config_fault_i,
  input  logic [MASTER_NUM-1:0] timeout_fault_i,
  input  logic [MASTER_NUM-1:0] response_fault_i,
  input  logic [MASTER_NUM-1:0] parity_fault_i,
  input  logic scheduler_tmr_fault_i,
  input  logic datapath_tmr_fault_i,
  input  logic [MASTER_NUM-1:0] engine_fsm_fault_i,
  input  logic cfg_ecc_uncorrectable_i,
  input  logic latent_self_test_fault_i,
  input  logic [15:0] cfg_ecc_correctable_count_i,
  output logic system_fault_o,
  output logic island_fault_o,
  output logic latent_fault_o
);
  assign system_fault_o = monitor_fault_i ||
                          illegal_config_fault_i ||
                          (|timeout_fault_i) ||
                          (|response_fault_i) ||
                          (|parity_fault_i);

  assign island_fault_o = scheduler_tmr_fault_i ||
                          datapath_tmr_fault_i ||
                          (|engine_fsm_fault_i) ||
                          cfg_ecc_uncorrectable_i;

  assign latent_fault_o = latent_self_test_fault_i ||
                          (cfg_ecc_correctable_count_i >= 16'd16);
endmodule
