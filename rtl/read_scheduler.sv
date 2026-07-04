module read_scheduler (
  input  logic        clk_i,
  input  logic        rst_ni,
  input  logic        enable_i,
  input  logic [31:0] read_interval_i,
  output logic        scan_start_o,
  output logic        tmr_mismatch_o
);
  logic [31:0] counter_a_q;
  logic [31:0] counter_b_q;
  logic [31:0] counter_c_q;
  logic [31:0] voted_counter;
  logic [31:0] interval_safe;

  assign interval_safe = (read_interval_i == 32'd0) ? 32'd1 : read_interval_i;

  tmr_voter #(
    .WIDTH(32)
  ) u_counter_voter (
    .a_i(counter_a_q),
    .b_i(counter_b_q),
    .c_i(counter_c_q),
    .voted_o(voted_counter),
    .mismatch_o(tmr_mismatch_o)
  );

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      counter_a_q  <= '0;
      counter_b_q  <= '0;
      counter_c_q  <= '0;
      scan_start_o <= 1'b0;
    end else begin
      scan_start_o <= 1'b0;

      if (!enable_i) begin
        counter_a_q <= '0;
        counter_b_q <= '0;
        counter_c_q <= '0;
      end else if (voted_counter >= interval_safe - 1'b1) begin
        counter_a_q  <= '0;
        counter_b_q  <= '0;
        counter_c_q  <= '0;
        scan_start_o <= 1'b1;
      end else begin
        counter_a_q <= voted_counter + 1'b1;
        counter_b_q <= voted_counter + 1'b1;
        counter_c_q <= voted_counter + 1'b1;
      end
    end
  end
endmodule
