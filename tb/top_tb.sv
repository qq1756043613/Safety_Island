`timescale 1ns/1ps

module top_tb;
  import uvm_pkg::*;
  import si_test_pkg::*;

  localparam int MASTER_NUM = 5;
  localparam int ADDR_WIDTH = 32;
  localparam int DATA_WIDTH = 64;
  localparam int ID_WIDTH   = 5;

  logic clk;
  logic rst_n;

  si_cfg_axi_if cfg_if(clk, rst_n);
  si_mon_axi_if mon_if[MASTER_NUM](clk, rst_n);
  si_status_if status_if(clk, rst_n);

  logic [MASTER_NUM*ID_WIDTH-1:0]   m_axi_arid;
  logic [MASTER_NUM*ADDR_WIDTH-1:0] m_axi_araddr;
  logic [MASTER_NUM*4-1:0]          m_axi_arlen;
  logic [MASTER_NUM*3-1:0]          m_axi_arsize;
  logic [MASTER_NUM*2-1:0]          m_axi_arburst;
  logic [MASTER_NUM-1:0]            m_axi_arvalid;
  logic [MASTER_NUM-1:0]            m_axi_arready;
  logic [MASTER_NUM-1:0]            m_axi_arparity;
  logic [MASTER_NUM*ID_WIDTH-1:0]   m_axi_rid;
  logic [MASTER_NUM*DATA_WIDTH-1:0] m_axi_rdata;
  logic [MASTER_NUM*2-1:0]          m_axi_rresp;
  logic [MASTER_NUM-1:0]            m_axi_rlast;
  logic [MASTER_NUM-1:0]            m_axi_rvalid;
  logic [MASTER_NUM-1:0]            m_axi_rready;
  logic [MASTER_NUM-1:0]            m_axi_rparity;

  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end

  initial begin
    rst_n = 1'b0;
    repeat (8) @(posedge clk);
    rst_n = 1'b1;
  end

  genvar gi;
  generate
    for (gi = 0; gi < MASTER_NUM; gi = gi + 1) begin : MON_CONNECT
      assign mon_if[gi].arid     = m_axi_arid[ID_WIDTH*(gi+1)-1:ID_WIDTH*gi];
      assign mon_if[gi].araddr   = m_axi_araddr[ADDR_WIDTH*(gi+1)-1:ADDR_WIDTH*gi];
      assign mon_if[gi].arlen    = m_axi_arlen[4*(gi+1)-1:4*gi];
      assign mon_if[gi].arsize   = m_axi_arsize[3*(gi+1)-1:3*gi];
      assign mon_if[gi].arburst  = m_axi_arburst[2*(gi+1)-1:2*gi];
      assign mon_if[gi].arvalid  = m_axi_arvalid[gi];
      assign mon_if[gi].arparity = m_axi_arparity[gi];
      assign m_axi_arready[gi]   = mon_if[gi].arready;

      assign m_axi_rid[ID_WIDTH*(gi+1)-1:ID_WIDTH*gi] = mon_if[gi].rid;
      assign m_axi_rdata[DATA_WIDTH*(gi+1)-1:DATA_WIDTH*gi] = mon_if[gi].rdata;
      assign m_axi_rresp[2*(gi+1)-1:2*gi] = mon_if[gi].rresp;
      assign m_axi_rlast[gi]   = mon_if[gi].rlast;
      assign m_axi_rvalid[gi]  = mon_if[gi].rvalid;
      assign mon_if[gi].rready = m_axi_rready[gi];
      assign m_axi_rparity[gi] = mon_if[gi].rparity;
    end
  endgenerate

  safety_island_top dut (
    .clk_i(clk),
    .rst_ni(rst_n),
    .s_axi_awaddr_i(cfg_if.awaddr),
    .s_axi_awvalid_i(cfg_if.awvalid),
    .s_axi_awready_o(cfg_if.awready),
    .s_axi_wdata_i(cfg_if.wdata),
    .s_axi_wstrb_i(cfg_if.wstrb),
    .s_axi_wvalid_i(cfg_if.wvalid),
    .s_axi_wready_o(cfg_if.wready),
    .s_axi_bresp_o(cfg_if.bresp),
    .s_axi_bvalid_o(cfg_if.bvalid),
    .s_axi_bready_i(cfg_if.bready),
    .s_axi_araddr_i(cfg_if.araddr),
    .s_axi_arvalid_i(cfg_if.arvalid),
    .s_axi_arready_o(cfg_if.arready),
    .s_axi_rdata_o(cfg_if.rdata),
    .s_axi_rresp_o(cfg_if.rresp),
    .s_axi_rvalid_o(cfg_if.rvalid),
    .s_axi_rready_i(cfg_if.rready),
    .m_axi_arid_o(m_axi_arid),
    .m_axi_araddr_o(m_axi_araddr),
    .m_axi_arlen_o(m_axi_arlen),
    .m_axi_arsize_o(m_axi_arsize),
    .m_axi_arburst_o(m_axi_arburst),
    .m_axi_arvalid_o(m_axi_arvalid),
    .m_axi_arready_i(m_axi_arready),
    .m_axi_arparity_o(m_axi_arparity),
    .m_axi_rid_i(m_axi_rid),
    .m_axi_rdata_i(m_axi_rdata),
    .m_axi_rresp_i(m_axi_rresp),
    .m_axi_rlast_i(m_axi_rlast),
    .m_axi_rvalid_i(m_axi_rvalid),
    .m_axi_rready_o(m_axi_rready),
    .m_axi_rparity_i(m_axi_rparity),
    .fault_detect_o(status_if.fault_detect),
    .safety_island_fault_detect_o(status_if.safety_island_fault_detect),
    .safety_island_latent_fault_detect_o(status_if.safety_island_latent_fault_detect)
  );

  initial begin
    uvm_config_db#(virtual si_cfg_axi_if)::set(null, "*cfg_agent*", "vif", cfg_if);
    uvm_config_db#(virtual si_status_if)::set(null, "*scoreboard*", "status_vif", status_if);
    uvm_config_db#(virtual si_status_if)::set(null, "*fault_injection*", "status_vif", status_if);
    for (int i = 0; i < MASTER_NUM; i++) begin
      uvm_config_db#(virtual si_mon_axi_if)::set(
        null, $sformatf("*master_agent%0d*", i), "vif", mon_if[i]);
    end
    run_test();
  end

`ifdef DUMP_FSDB
  initial begin
    $fsdbDumpfile("safety_island.fsdb");
    $fsdbDumpvars(0, top_tb);
  end
`endif
endmodule
