module axi_slave_cfg #(
  parameter int ADDR_WIDTH = axi4_types_pkg::AXI_ADDR_WIDTH,
  parameter int DATA_WIDTH = axi4_types_pkg::AXI_DATA_WIDTH
) (
  input  logic clk_i,
  input  logic rst_ni,

  input  logic [ADDR_WIDTH-1:0]     s_axi_awaddr_i,
  input  logic                      s_axi_awvalid_i,
  output logic                      s_axi_awready_o,
  input  logic [DATA_WIDTH-1:0]     s_axi_wdata_i,
  input  logic [(DATA_WIDTH/8)-1:0] s_axi_wstrb_i,
  input  logic                      s_axi_wvalid_i,
  output logic                      s_axi_wready_o,
  output logic [1:0]                s_axi_bresp_o,
  output logic                      s_axi_bvalid_o,
  input  logic                      s_axi_bready_i,

  input  logic [ADDR_WIDTH-1:0]     s_axi_araddr_i,
  input  logic                      s_axi_arvalid_i,
  output logic                      s_axi_arready_o,
  output logic [DATA_WIDTH-1:0]     s_axi_rdata_o,
  output logic [1:0]                s_axi_rresp_o,
  output logic                      s_axi_rvalid_o,
  input  logic                      s_axi_rready_i,

  output logic                      cfg_wr_en_o,
  output logic [ADDR_WIDTH-1:0]     cfg_wr_addr_o,
  output logic [DATA_WIDTH-1:0]     cfg_wr_data_o,
  input  logic                      cfg_wr_error_i,

  output logic                      cfg_rd_en_o,
  output logic [ADDR_WIDTH-1:0]     cfg_rd_addr_o,
  input  logic [DATA_WIDTH-1:0]     cfg_rd_data_i,
  input  logic                      cfg_rd_error_i
);
  import axi4_types_pkg::*;

  logic aw_seen_q;
  logic w_seen_q;
  logic [ADDR_WIDTH-1:0] awaddr_q;
  logic [DATA_WIDTH-1:0] wdata_q;
  logic [(DATA_WIDTH/8)-1:0] wstrb_q;
  logic aw_hs;
  logic w_hs;
  logic wr_fire;
  logic ar_hs;

  assign s_axi_awready_o = !aw_seen_q;
  assign s_axi_wready_o  = !w_seen_q;
  assign s_axi_arready_o = !s_axi_rvalid_o;

  assign aw_hs   = s_axi_awvalid_i && s_axi_awready_o;
  assign w_hs    = s_axi_wvalid_i  && s_axi_wready_o;
  assign ar_hs   = s_axi_arvalid_i && s_axi_arready_o;
  assign wr_fire = (aw_seen_q || aw_hs) && (w_seen_q || w_hs) && !s_axi_bvalid_o;

  assign cfg_wr_en_o   = wr_fire;
  assign cfg_wr_addr_o = aw_hs ? s_axi_awaddr_i : awaddr_q;
  assign cfg_wr_data_o = w_hs  ? s_axi_wdata_i  : wdata_q;
  assign cfg_rd_en_o   = ar_hs;
  assign cfg_rd_addr_o = s_axi_araddr_i;

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      aw_seen_q      <= 1'b0;
      w_seen_q       <= 1'b0;
      awaddr_q       <= '0;
      wdata_q        <= '0;
      wstrb_q        <= '0;
      s_axi_bresp_o  <= AXI_RESP_OKAY;
      s_axi_bvalid_o <= 1'b0;
      s_axi_rdata_o  <= '0;
      s_axi_rresp_o  <= AXI_RESP_OKAY;
      s_axi_rvalid_o <= 1'b0;
    end else begin
      if (aw_hs) begin
        awaddr_q  <= s_axi_awaddr_i;
        aw_seen_q <= 1'b1;
      end
      if (w_hs) begin
        wdata_q  <= s_axi_wdata_i;
        wstrb_q  <= s_axi_wstrb_i;
        w_seen_q <= 1'b1;
      end

      if (wr_fire) begin
        aw_seen_q      <= 1'b0;
        w_seen_q       <= 1'b0;
        s_axi_bresp_o  <= cfg_wr_error_i ? AXI_RESP_SLVERR : AXI_RESP_OKAY;
        s_axi_bvalid_o <= 1'b1;
      end else if (s_axi_bvalid_o && s_axi_bready_i) begin
        s_axi_bvalid_o <= 1'b0;
      end

      if (ar_hs) begin
        s_axi_rdata_o  <= cfg_rd_data_i;
        s_axi_rresp_o  <= cfg_rd_error_i ? AXI_RESP_DECERR : AXI_RESP_OKAY;
        s_axi_rvalid_o <= 1'b1;
      end else if (s_axi_rvalid_o && s_axi_rready_i) begin
        s_axi_rvalid_o <= 1'b0;
      end
    end
  end
endmodule
