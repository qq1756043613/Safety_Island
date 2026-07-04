module axi_master_read_engine #(
  parameter int MASTER_ID          = 0,
  parameter int OFFSET_NUM         = safety_island_pkg::SI_OFFSET_NUM,
  parameter int OUTSTANDING_DEPTH  = safety_island_pkg::SI_OUTSTANDING_DEPTH,
  parameter int ADDR_WIDTH         = axi4_types_pkg::AXI_ADDR_WIDTH,
  parameter int DATA_WIDTH         = axi4_types_pkg::AXI_DATA_WIDTH,
  parameter int ID_WIDTH           = axi4_types_pkg::AXI_ID_WIDTH
) (
  input  logic clk_i,
  input  logic rst_ni,
  input  logic scan_start_i,
  input  logic enable_i,
  input  logic parity_enable_i,
  input  logic [15:0] timeout_limit_i,
  input  logic [ADDR_WIDTH-1:0] base_addr_i,
  input  logic [ADDR_WIDTH-1:0] offset_addr_i [OFFSET_NUM],
  input  logic [DATA_WIDTH-1:0] mask_i        [OFFSET_NUM],
  input  logic [3:0]            burst_len_i   [OFFSET_NUM],
  input  logic [1:0]            burst_type_i  [OFFSET_NUM],
  input  logic                  offset_enable_i [OFFSET_NUM],

  output logic [ID_WIDTH-1:0]   m_axi_arid_o,
  output logic [ADDR_WIDTH-1:0] m_axi_araddr_o,
  output logic [3:0]            m_axi_arlen_o,
  output logic [2:0]            m_axi_arsize_o,
  output logic [1:0]            m_axi_arburst_o,
  output logic                  m_axi_arvalid_o,
  input  logic                  m_axi_arready_i,
  output logic                  m_axi_arparity_o,

  input  logic [ID_WIDTH-1:0]   m_axi_rid_i,
  input  logic [DATA_WIDTH-1:0] m_axi_rdata_i,
  input  logic [1:0]            m_axi_rresp_i,
  input  logic                  m_axi_rlast_i,
  input  logic                  m_axi_rvalid_i,
  output logic                  m_axi_rready_o,
  input  logic                  m_axi_rparity_i,

  output logic                  data_valid_o,
  output logic [DATA_WIDTH-1:0] data_o,
  output logic                  scan_done_o,
  output logic                  timeout_fault_o,
  output logic                  response_fault_o,
  output logic                  parity_fault_o,
  output logic                  fsm_fault_o
);
  import axi4_types_pkg::*;
  import safety_island_pkg::*;

  localparam int SLOT_W = $clog2(OUTSTANDING_DEPTH);

  typedef enum logic [1:0] {
    ENG_IDLE  = 2'd0,
    ENG_ISSUE = 2'd1,
    ENG_DRAIN = 2'd2
  } engine_state_e;

  engine_state_e state_q;
  logic [5:0] issue_idx_q;
  logic [5:0] slot_offset_q [OUTSTANDING_DEPTH];
  logic [DATA_WIDTH-1:0] slot_mask_q [OUTSTANDING_DEPTH];
  logic [15:0] slot_timer_q [OUTSTANDING_DEPTH];
  logic slot_active_q [OUTSTANDING_DEPTH];
  logic slot_seen_last_q [OUTSTANDING_DEPTH];
  logic done_reported_q;
  logic [SLOT_W-1:0] pending_slot_q;
  logic [SLOT_W-1:0] free_slot;
  logic              free_slot_valid;
  logic [SLOT_W-1:0] r_slot;
  logic              r_slot_valid;
  logic [3:0]        active_count;
  logic              ar_hs;
  logic              state_valid;
  logic              parity_error;
  integer            s;

  assign ar_hs          = m_axi_arvalid_o && m_axi_arready_i;
  assign m_axi_rready_o = 1'b1;
  assign m_axi_arsize_o = 3'd3;
  assign m_axi_arparity_o = ^{m_axi_arid_o, m_axi_araddr_o, m_axi_arlen_o,
                              m_axi_arsize_o, m_axi_arburst_o};
  assign r_slot = m_axi_rid_i[SLOT_W-1:0];

  always_comb begin
    active_count    = '0;
    free_slot       = '0;
    free_slot_valid = 1'b0;
    r_slot_valid    = 1'b0;

    for (s = 0; s < OUTSTANDING_DEPTH; s = s + 1) begin
      if (slot_active_q[s]) begin
        active_count = active_count + 1'b1;
      end else if (!free_slot_valid) begin
        free_slot       = s[SLOT_W-1:0];
        free_slot_valid = 1'b1;
      end
    end

    if (m_axi_rvalid_i && slot_active_q[r_slot]) begin
      r_slot_valid = 1'b1;
    end
  end

  parity_checker #(
    .WIDTH(ID_WIDTH + DATA_WIDTH + 3)
  ) u_r_parity (
    .data_i({m_axi_rid_i, m_axi_rdata_i, m_axi_rresp_i, m_axi_rlast_i}),
    .parity_i(m_axi_rparity_i),
    .valid_i(parity_enable_i && m_axi_rvalid_i),
    .parity_o(),
    .parity_error_o(parity_error)
  );

  assign state_valid = (state_q == ENG_IDLE) || (state_q == ENG_ISSUE) ||
                       (state_q == ENG_DRAIN);

  fsm_checker #(
    .STATE_WIDTH(2)
  ) u_fsm_checker (
    .state_i(state_q),
    .state_valid_i(state_valid),
    .illegal_state_o(fsm_fault_o)
  );

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      state_q          <= ENG_IDLE;
      issue_idx_q      <= '0;
      m_axi_arid_o     <= '0;
      m_axi_araddr_o   <= '0;
      m_axi_arlen_o    <= '0;
      m_axi_arburst_o  <= AXI_BURST_INCR;
      m_axi_arvalid_o  <= 1'b0;
      pending_slot_q   <= '0;
      data_valid_o     <= 1'b0;
      data_o           <= '0;
      scan_done_o      <= 1'b0;
      timeout_fault_o  <= 1'b0;
      response_fault_o <= 1'b0;
      parity_fault_o   <= 1'b0;
      done_reported_q  <= 1'b0;
      for (s = 0; s < OUTSTANDING_DEPTH; s = s + 1) begin
        slot_offset_q[s]    <= '0;
        slot_mask_q[s]      <= '0;
        slot_timer_q[s]     <= '0;
        slot_active_q[s]    <= 1'b0;
        slot_seen_last_q[s] <= 1'b0;
      end
    end else begin
      data_valid_o     <= 1'b0;
      scan_done_o      <= 1'b0;
      timeout_fault_o  <= 1'b0;
      response_fault_o <= 1'b0;
      parity_fault_o   <= 1'b0;

      for (s = 0; s < OUTSTANDING_DEPTH; s = s + 1) begin
        if (slot_active_q[s]) begin
          slot_timer_q[s] <= slot_timer_q[s] + 1'b1;
          if (slot_timer_q[s] >= timeout_limit_i) begin
            slot_active_q[s]   <= 1'b0;
            timeout_fault_o    <= 1'b1;
            slot_timer_q[s]    <= '0;
          end
        end
      end

      if (m_axi_rvalid_i) begin
        if (r_slot_valid) begin
          data_valid_o <= 1'b1;
          data_o       <= m_axi_rdata_i & slot_mask_q[r_slot];

          if (m_axi_rresp_i != AXI_RESP_OKAY) begin
            response_fault_o <= 1'b1;
          end
          if (parity_error) begin
            parity_fault_o <= 1'b1;
          end
          if (m_axi_rlast_i) begin
            slot_active_q[r_slot]    <= 1'b0;
            slot_seen_last_q[r_slot] <= 1'b1;
          end
        end else begin
          response_fault_o <= 1'b1;
        end
      end

      if (scan_start_i && enable_i) begin
        state_q         <= ENG_ISSUE;
        issue_idx_q     <= '0;
        done_reported_q <= 1'b0;
      end

      unique case (state_q)
        ENG_IDLE: begin
          m_axi_arvalid_o <= 1'b0;
          if (scan_start_i && enable_i) begin
            state_q <= ENG_ISSUE;
          end
        end

        ENG_ISSUE: begin
          if (!m_axi_arvalid_o && (active_count < OUTSTANDING_DEPTH)) begin
            if (issue_idx_q >= OFFSET_NUM) begin
              state_q <= ENG_DRAIN;
            end else if (!offset_enable_i[issue_idx_q]) begin
              issue_idx_q <= issue_idx_q + 1'b1;
            end else if (free_slot_valid) begin
              m_axi_arid_o    <= {{(ID_WIDTH-SLOT_W){1'b0}}, free_slot};
              m_axi_araddr_o  <= base_addr_i + offset_addr_i[issue_idx_q];
              m_axi_arlen_o   <= burst_len_i[issue_idx_q];
              m_axi_arburst_o <= burst_type_i[issue_idx_q];
              m_axi_arvalid_o <= 1'b1;
              pending_slot_q  <= free_slot;
            end
          end

          if (ar_hs) begin
            slot_active_q[pending_slot_q]    <= 1'b1;
            slot_seen_last_q[pending_slot_q] <= 1'b0;
            slot_offset_q[pending_slot_q]    <= issue_idx_q;
            slot_mask_q[pending_slot_q]      <= mask_i[issue_idx_q];
            slot_timer_q[pending_slot_q]     <= '0;
            m_axi_arvalid_o             <= 1'b0;
            issue_idx_q                 <= issue_idx_q + 1'b1;
          end
        end

        ENG_DRAIN: begin
          m_axi_arvalid_o <= 1'b0;
          if ((active_count == 0) && !done_reported_q) begin
            scan_done_o     <= 1'b1;
            done_reported_q <= 1'b1;
            state_q         <= ENG_IDLE;
          end
        end

        default: begin
          state_q <= ENG_IDLE;
        end
      endcase

      if (!enable_i) begin
        state_q         <= ENG_IDLE;
        m_axi_arvalid_o <= 1'b0;
        done_reported_q <= 1'b0;
        for (s = 0; s < OUTSTANDING_DEPTH; s = s + 1) begin
          slot_active_q[s] <= 1'b0;
          slot_timer_q[s]  <= '0;
        end
      end
    end
  end
endmodule
