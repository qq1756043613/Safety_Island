interface si_cfg_axi_if #(
  parameter int ADDR_WIDTH = 32,
  parameter int DATA_WIDTH = 64
) (
  input logic clk,
  input logic rst_n
);
  logic [ADDR_WIDTH-1:0]     awaddr;
  logic                      awvalid;
  logic                      awready;
  logic [DATA_WIDTH-1:0]     wdata;
  logic [(DATA_WIDTH/8)-1:0] wstrb;
  logic                      wvalid;
  logic                      wready;
  logic [1:0]                bresp;
  logic                      bvalid;
  logic                      bready;
  logic [ADDR_WIDTH-1:0]     araddr;
  logic                      arvalid;
  logic                      arready;
  logic [DATA_WIDTH-1:0]     rdata;
  logic [1:0]                rresp;
  logic                      rvalid;
  logic                      rready;

  task automatic init_master();
    awaddr  <= '0;
    awvalid <= 1'b0;
    wdata   <= '0;
    wstrb   <= '1;
    wvalid  <= 1'b0;
    bready  <= 1'b1;
    araddr  <= '0;
    arvalid <= 1'b0;
    rready  <= 1'b1;
  endtask

  task automatic axi_write(input logic [ADDR_WIDTH-1:0] addr,
                           input logic [DATA_WIDTH-1:0] data,
                           output logic [1:0] resp);
    @(posedge clk);
    awaddr  <= addr;
    wdata   <= data;
    wstrb   <= '1;
    awvalid <= 1'b1;
    wvalid  <= 1'b1;
    wait (awready && wready);
    @(posedge clk);
    awvalid <= 1'b0;
    wvalid  <= 1'b0;
    wait (bvalid);
    resp = bresp;
    @(posedge clk);
  endtask

  task automatic axi_read(input logic [ADDR_WIDTH-1:0] addr,
                          output logic [DATA_WIDTH-1:0] data,
                          output logic [1:0] resp);
    @(posedge clk);
    araddr  <= addr;
    arvalid <= 1'b1;
    wait (arready);
    @(posedge clk);
    arvalid <= 1'b0;
    wait (rvalid);
    data = rdata;
    resp = rresp;
    @(posedge clk);
  endtask
endinterface

interface si_mon_axi_if #(
  parameter int ADDR_WIDTH = 32,
  parameter int DATA_WIDTH = 64,
  parameter int ID_WIDTH   = 5
) (
  input logic clk,
  input logic rst_n
);
  logic [ID_WIDTH-1:0]   arid;
  logic [ADDR_WIDTH-1:0] araddr;
  logic [3:0]            arlen;
  logic [2:0]            arsize;
  logic [1:0]            arburst;
  logic                  arvalid;
  logic                  arready;
  logic                  arparity;
  logic [ID_WIDTH-1:0]   rid;
  logic [DATA_WIDTH-1:0] rdata;
  logic [1:0]            rresp;
  logic                  rlast;
  logic                  rvalid;
  logic                  rready;
  logic                  rparity;

  task automatic init_slave();
    arready <= 1'b1;
    rid     <= '0;
    rdata   <= '0;
    rresp   <= 2'b00;
    rlast   <= 1'b0;
    rvalid  <= 1'b0;
    rparity <= 1'b0;
  endtask
endinterface

interface si_status_if(input logic clk, input logic rst_n);
  logic fault_detect;
  logic safety_island_fault_detect;
  logic safety_island_latent_fault_detect;
endinterface
