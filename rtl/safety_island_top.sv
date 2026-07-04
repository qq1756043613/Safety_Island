module safety_island_top #(
  parameter int MASTER_NUM        = safety_island_pkg::SI_MASTER_NUM,
  parameter int OFFSET_NUM        = safety_island_pkg::SI_OFFSET_NUM,
  parameter int OUTSTANDING_DEPTH = safety_island_pkg::SI_OUTSTANDING_DEPTH,
  parameter int ADDR_WIDTH        = axi4_types_pkg::AXI_ADDR_WIDTH,
  parameter int DATA_WIDTH        = axi4_types_pkg::AXI_DATA_WIDTH,
  parameter int ID_WIDTH          = axi4_types_pkg::AXI_ID_WIDTH
) (
  input  logic clk_i,
  input  logic rst_ni,

  input  logic [ADDR_WIDTH-1:0]       s_axi_awaddr_i,
  input  logic                        s_axi_awvalid_i,
  output logic                        s_axi_awready_o,
  input  logic [DATA_WIDTH-1:0]       s_axi_wdata_i,
  input  logic [(DATA_WIDTH/8)-1:0]   s_axi_wstrb_i,
  input  logic                        s_axi_wvalid_i,
  output logic                        s_axi_wready_o,
  output logic [1:0]                  s_axi_bresp_o,
  output logic                        s_axi_bvalid_o,
  input  logic                        s_axi_bready_i,
  input  logic [ADDR_WIDTH-1:0]       s_axi_araddr_i,
  input  logic                        s_axi_arvalid_i,
  output logic                        s_axi_arready_o,
  output logic [DATA_WIDTH-1:0]       s_axi_rdata_o,
  output logic [1:0]                  s_axi_rresp_o,
  output logic                        s_axi_rvalid_o,
  input  logic                        s_axi_rready_i,

  output logic [MASTER_NUM*ID_WIDTH-1:0]   m_axi_arid_o,
  output logic [MASTER_NUM*ADDR_WIDTH-1:0] m_axi_araddr_o,
  output logic [MASTER_NUM*4-1:0]          m_axi_arlen_o,
  output logic [MASTER_NUM*3-1:0]          m_axi_arsize_o,
  output logic [MASTER_NUM*2-1:0]          m_axi_arburst_o,
  output logic [MASTER_NUM-1:0]            m_axi_arvalid_o,
  input  logic [MASTER_NUM-1:0]            m_axi_arready_i,
  output logic [MASTER_NUM-1:0]            m_axi_arparity_o,

  input  logic [MASTER_NUM*ID_WIDTH-1:0]   m_axi_rid_i,
  input  logic [MASTER_NUM*DATA_WIDTH-1:0] m_axi_rdata_i,
  input  logic [MASTER_NUM*2-1:0]          m_axi_rresp_i,
  input  logic [MASTER_NUM-1:0]            m_axi_rlast_i,
  input  logic [MASTER_NUM-1:0]            m_axi_rvalid_i,
  output logic [MASTER_NUM-1:0]            m_axi_rready_o,
  input  logic [MASTER_NUM-1:0]            m_axi_rparity_i,

  output logic fault_detect_o,
  output logic safety_island_fault_detect_o,
  output logic safety_island_latent_fault_detect_o
);
  import safety_island_pkg::*;

  logic cfg_wr_en;
  logic [ADDR_WIDTH-1:0] cfg_wr_addr;
  logic [DATA_WIDTH-1:0] cfg_wr_data;
  logic cfg_wr_error;
  logic cfg_rd_en;
  logic [ADDR_WIDTH-1:0] cfg_rd_addr;
  logic [DATA_WIDTH-1:0] cfg_rd_data;
  logic cfg_rd_error;

  logic module_enable;
  logic self_test_enable;
  logic parity_enable;
  logic clear_faults;
  logic [31:0] read_interval;
  logic [15:0] timeout_limit;
  logic [MASTER_NUM-1:0] master_enable;
  logic [ADDR_WIDTH-1:0] base_addr   [MASTER_NUM];
  logic [ADDR_WIDTH-1:0] offset_addr [MASTER_NUM][OFFSET_NUM];
  logic [DATA_WIDTH-1:0] mask        [MASTER_NUM][OFFSET_NUM];
  logic [3:0]            burst_len   [MASTER_NUM][OFFSET_NUM];
  logic [1:0]            burst_type  [MASTER_NUM][OFFSET_NUM];
  logic                  offset_enable [MASTER_NUM][OFFSET_NUM];
  logic illegal_config_fault;
  logic cfg_ecc_uncorrectable_fault;
  logic [15:0] cfg_ecc_correctable_count;

  logic scan_start;
  logic scheduler_tmr_fault;
  logic [MASTER_NUM-1:0] engine_enable;
  logic [MASTER_NUM-1:0] engine_data_valid;
  logic [DATA_WIDTH-1:0] engine_data [MASTER_NUM];
  logic [MASTER_NUM-1:0] engine_scan_done;
  logic [MASTER_NUM-1:0] processor_scan_done;
  logic [MASTER_NUM-1:0] timeout_fault;
  logic [MASTER_NUM-1:0] response_fault;
  logic [MASTER_NUM-1:0] parity_fault;
  logic [MASTER_NUM-1:0] engine_fsm_fault;
  logic processor_result_valid;
  logic [DATA_WIDTH-1:0] processor_or_result;
  logic monitor_fault;
  logic datapath_tmr_fault;
  logic self_test_force_mismatch;
  logic self_test_pulse;
  logic latent_self_test_fault;
  logic system_fault;
  logic island_fault;
  logic latent_fault;

  logic [ID_WIDTH-1:0]   m_arid     [MASTER_NUM];
  logic [ADDR_WIDTH-1:0] m_araddr   [MASTER_NUM];
  logic [3:0]            m_arlen    [MASTER_NUM];
  logic [2:0]            m_arsize   [MASTER_NUM];
  logic [1:0]            m_arburst  [MASTER_NUM];
  logic [ID_WIDTH-1:0]   m_rid      [MASTER_NUM];
  logic [DATA_WIDTH-1:0] m_rdata    [MASTER_NUM];
  logic [1:0]            m_rresp    [MASTER_NUM];

  genvar master_idx;

  assign self_test_force_mismatch = 1'b0;

  axi_slave_cfg #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH)
  ) u_axi_slave_cfg (
    .clk_i(clk_i),
    .rst_ni(rst_ni),
    .s_axi_awaddr_i(s_axi_awaddr_i),
    .s_axi_awvalid_i(s_axi_awvalid_i),
    .s_axi_awready_o(s_axi_awready_o),
    .s_axi_wdata_i(s_axi_wdata_i),
    .s_axi_wstrb_i(s_axi_wstrb_i),
    .s_axi_wvalid_i(s_axi_wvalid_i),
    .s_axi_wready_o(s_axi_wready_o),
    .s_axi_bresp_o(s_axi_bresp_o),
    .s_axi_bvalid_o(s_axi_bvalid_o),
    .s_axi_bready_i(s_axi_bready_i),
    .s_axi_araddr_i(s_axi_araddr_i),
    .s_axi_arvalid_i(s_axi_arvalid_i),
    .s_axi_arready_o(s_axi_arready_o),
    .s_axi_rdata_o(s_axi_rdata_o),
    .s_axi_rresp_o(s_axi_rresp_o),
    .s_axi_rvalid_o(s_axi_rvalid_o),
    .s_axi_rready_i(s_axi_rready_i),
    .cfg_wr_en_o(cfg_wr_en),
    .cfg_wr_addr_o(cfg_wr_addr),
    .cfg_wr_data_o(cfg_wr_data),
    .cfg_wr_error_i(cfg_wr_error),
    .cfg_rd_en_o(cfg_rd_en),
    .cfg_rd_addr_o(cfg_rd_addr),
    .cfg_rd_data_i(cfg_rd_data),
    .cfg_rd_error_i(cfg_rd_error)
  );

  cfg_register_file #(
    .MASTER_NUM(MASTER_NUM),
    .OFFSET_NUM(OFFSET_NUM),
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH)
  ) u_cfg_register_file (
    .clk_i(clk_i),
    .rst_ni(rst_ni),
    .cfg_wr_en_i(cfg_wr_en),
    .cfg_wr_addr_i(cfg_wr_addr),
    .cfg_wr_data_i(cfg_wr_data),
    .cfg_wr_error_o(cfg_wr_error),
    .cfg_rd_en_i(cfg_rd_en),
    .cfg_rd_addr_i(cfg_rd_addr),
    .cfg_rd_data_o(cfg_rd_data),
    .cfg_rd_error_o(cfg_rd_error),
    .fault_status_i({safety_island_latent_fault_detect_o,
                     safety_island_fault_detect_o,
                     fault_detect_o}),
    .module_enable_o(module_enable),
    .self_test_enable_o(self_test_enable),
    .parity_enable_o(parity_enable),
    .clear_faults_o(clear_faults),
    .read_interval_o(read_interval),
    .timeout_limit_o(timeout_limit),
    .master_enable_o(master_enable),
    .base_addr_o(base_addr),
    .offset_addr_o(offset_addr),
    .mask_o(mask),
    .burst_len_o(burst_len),
    .burst_type_o(burst_type),
    .offset_enable_o(offset_enable),
    .illegal_config_fault_o(illegal_config_fault),
    .ecc_uncorrectable_fault_o(cfg_ecc_uncorrectable_fault),
    .ecc_correctable_count_o(cfg_ecc_correctable_count)
  );

  read_scheduler u_read_scheduler (
    .clk_i(clk_i),
    .rst_ni(rst_ni),
    .enable_i(module_enable),
    .read_interval_i(read_interval),
    .scan_start_o(scan_start),
    .tmr_mismatch_o(scheduler_tmr_fault)
  );

  generate
    for (master_idx = 0; master_idx < MASTER_NUM; master_idx = master_idx + 1) begin : M_AXI_GEN
      assign engine_enable[master_idx] = module_enable && master_enable[master_idx];

      assign m_axi_arid_o[ID_WIDTH*(master_idx+1)-1:ID_WIDTH*master_idx] =
             m_arid[master_idx];
      assign m_axi_araddr_o[ADDR_WIDTH*(master_idx+1)-1:ADDR_WIDTH*master_idx] =
             m_araddr[master_idx];
      assign m_axi_arlen_o[4*(master_idx+1)-1:4*master_idx] =
             m_arlen[master_idx];
      assign m_axi_arsize_o[3*(master_idx+1)-1:3*master_idx] =
             m_arsize[master_idx];
      assign m_axi_arburst_o[2*(master_idx+1)-1:2*master_idx] =
             m_arburst[master_idx];

      assign m_rid[master_idx] =
             m_axi_rid_i[ID_WIDTH*(master_idx+1)-1:ID_WIDTH*master_idx];
      assign m_rdata[master_idx] =
             m_axi_rdata_i[DATA_WIDTH*(master_idx+1)-1:DATA_WIDTH*master_idx];
      assign m_rresp[master_idx] =
             m_axi_rresp_i[2*(master_idx+1)-1:2*master_idx];

      assign processor_scan_done[master_idx] =
             engine_enable[master_idx] ? engine_scan_done[master_idx] : 1'b1;

      axi_master_read_engine #(
        .MASTER_ID(master_idx),
        .OFFSET_NUM(OFFSET_NUM),
        .OUTSTANDING_DEPTH(OUTSTANDING_DEPTH),
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .ID_WIDTH(ID_WIDTH)
      ) u_read_engine (
        .clk_i(clk_i),
        .rst_ni(rst_ni),
        .scan_start_i(scan_start),
        .enable_i(engine_enable[master_idx]),
        .parity_enable_i(parity_enable),
        .timeout_limit_i(timeout_limit),
        .base_addr_i(base_addr[master_idx]),
        .offset_addr_i(offset_addr[master_idx]),
        .mask_i(mask[master_idx]),
        .burst_len_i(burst_len[master_idx]),
        .burst_type_i(burst_type[master_idx]),
        .offset_enable_i(offset_enable[master_idx]),
        .m_axi_arid_o(m_arid[master_idx]),
        .m_axi_araddr_o(m_araddr[master_idx]),
        .m_axi_arlen_o(m_arlen[master_idx]),
        .m_axi_arsize_o(m_arsize[master_idx]),
        .m_axi_arburst_o(m_arburst[master_idx]),
        .m_axi_arvalid_o(m_axi_arvalid_o[master_idx]),
        .m_axi_arready_i(m_axi_arready_i[master_idx]),
        .m_axi_arparity_o(m_axi_arparity_o[master_idx]),
        .m_axi_rid_i(m_rid[master_idx]),
        .m_axi_rdata_i(m_rdata[master_idx]),
        .m_axi_rresp_i(m_rresp[master_idx]),
        .m_axi_rlast_i(m_axi_rlast_i[master_idx]),
        .m_axi_rvalid_i(m_axi_rvalid_i[master_idx]),
        .m_axi_rready_o(m_axi_rready_o[master_idx]),
        .m_axi_rparity_i(m_axi_rparity_i[master_idx]),
        .data_valid_o(engine_data_valid[master_idx]),
        .data_o(engine_data[master_idx]),
        .scan_done_o(engine_scan_done[master_idx]),
        .timeout_fault_o(timeout_fault[master_idx]),
        .response_fault_o(response_fault[master_idx]),
        .parity_fault_o(parity_fault[master_idx]),
        .fsm_fault_o(engine_fsm_fault[master_idx])
      );
    end
  endgenerate

  data_processor #(
    .MASTER_NUM(MASTER_NUM),
    .DATA_WIDTH(DATA_WIDTH)
  ) u_data_processor (
    .clk_i(clk_i),
    .rst_ni(rst_ni),
    .scan_start_i(scan_start),
    .data_valid_i(engine_data_valid),
    .data_i(engine_data),
    .scan_done_i(processor_scan_done),
    .result_valid_o(processor_result_valid),
    .or_result_o(processor_or_result),
    .fault_result_o(monitor_fault),
    .tmr_mismatch_o(datapath_tmr_fault)
  );

  self_test_controller u_self_test_controller (
    .clk_i(clk_i),
    .rst_ni(rst_ni),
    .enable_i(self_test_enable),
    .force_mismatch_i(self_test_force_mismatch),
    .self_test_pulse_o(self_test_pulse),
    .latent_fault_o(latent_self_test_fault)
  );

  fault_detector #(
    .MASTER_NUM(MASTER_NUM)
  ) u_fault_detector (
    .monitor_fault_i(processor_result_valid && monitor_fault),
    .illegal_config_fault_i(illegal_config_fault),
    .timeout_fault_i(timeout_fault),
    .response_fault_i(response_fault),
    .parity_fault_i(parity_fault),
    .scheduler_tmr_fault_i(scheduler_tmr_fault),
    .datapath_tmr_fault_i(datapath_tmr_fault),
    .engine_fsm_fault_i(engine_fsm_fault),
    .cfg_ecc_uncorrectable_i(cfg_ecc_uncorrectable_fault),
    .latent_self_test_fault_i(latent_self_test_fault),
    .cfg_ecc_correctable_count_i(cfg_ecc_correctable_count),
    .system_fault_o(system_fault),
    .island_fault_o(island_fault),
    .latent_fault_o(latent_fault)
  );

  fault_manager u_fault_manager (
    .clk_i(clk_i),
    .rst_ni(rst_ni),
    .clear_i(clear_faults),
    .system_fault_i(system_fault),
    .island_fault_i(island_fault),
    .latent_fault_i(latent_fault),
    .fault_detect_o(fault_detect_o),
    .safety_island_fault_detect_o(safety_island_fault_detect_o),
    .safety_island_latent_fault_detect_o(safety_island_latent_fault_detect_o)
  );
endmodule
