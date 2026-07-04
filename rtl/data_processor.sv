module data_processor #(
  parameter int MASTER_NUM = safety_island_pkg::SI_MASTER_NUM,
  parameter int DATA_WIDTH = axi4_types_pkg::AXI_DATA_WIDTH
) (
  input  logic clk_i,
  input  logic rst_ni,
  input  logic scan_start_i,
  input  logic [MASTER_NUM-1:0] data_valid_i,
  input  logic [DATA_WIDTH-1:0] data_i [MASTER_NUM],
  input  logic [MASTER_NUM-1:0] scan_done_i,
  output logic result_valid_o,
  output logic [DATA_WIDTH-1:0] or_result_o,
  output logic fault_result_o,
  output logic tmr_mismatch_o
);
  logic [DATA_WIDTH-1:0] accum_a_q;
  logic [DATA_WIDTH-1:0] accum_b_q;
  logic [DATA_WIDTH-1:0] accum_c_q;
  logic [DATA_WIDTH-1:0] voted_accum;
  logic [DATA_WIDTH-1:0] cycle_or;
  logic done_seen_q;
  integer m;

  tmr_voter #(
    .WIDTH(DATA_WIDTH)
  ) u_accum_voter (
    .a_i(accum_a_q),
    .b_i(accum_b_q),
    .c_i(accum_c_q),
    .voted_o(voted_accum),
    .mismatch_o(tmr_mismatch_o)
  );

  always_comb begin
    cycle_or = '0;
    for (m = 0; m < MASTER_NUM; m = m + 1) begin
      if (data_valid_i[m]) begin
        cycle_or |= data_i[m];
      end
    end
  end

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      accum_a_q      <= '0;
      accum_b_q      <= '0;
      accum_c_q      <= '0;
      result_valid_o <= 1'b0;
      or_result_o    <= '0;
      fault_result_o <= 1'b0;
      done_seen_q    <= 1'b0;
    end else begin
      result_valid_o <= 1'b0;

      if (scan_start_i) begin
        accum_a_q   <= '0;
        accum_b_q   <= '0;
        accum_c_q   <= '0;
        done_seen_q <= 1'b0;
      end else begin
        if (|data_valid_i) begin
          accum_a_q <= accum_a_q | cycle_or;
          accum_b_q <= accum_b_q | cycle_or;
          accum_c_q <= accum_c_q | cycle_or;
        end
      end

      if ((&scan_done_i) && !done_seen_q) begin
        or_result_o    <= voted_accum;
        fault_result_o <= |voted_accum;
        result_valid_o <= 1'b1;
        done_seen_q    <= 1'b1;
      end
    end
  end
endmodule
