module self_test_controller #(
  parameter int PERIOD_CYCLES = 1024
) (
  input  logic clk_i,
  input  logic rst_ni,
  input  logic enable_i,
  input  logic force_mismatch_i,
  output logic self_test_pulse_o,
  output logic latent_fault_o
);
  logic [$clog2(PERIOD_CYCLES+1)-1:0] period_q;
  logic [15:0] lfsr_a_q;
  logic [15:0] lfsr_b_q;
  logic [15:0] next_lfsr;

  assign next_lfsr = {lfsr_a_q[14:0],
                      lfsr_a_q[15] ^ lfsr_a_q[13] ^
                      lfsr_a_q[12] ^ lfsr_a_q[10]};

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      period_q          <= '0;
      lfsr_a_q          <= 16'hace1;
      lfsr_b_q          <= 16'hace1;
      self_test_pulse_o <= 1'b0;
      latent_fault_o    <= 1'b0;
    end else begin
      self_test_pulse_o <= 1'b0;

      if (!enable_i) begin
        period_q <= '0;
      end else if (period_q == PERIOD_CYCLES - 1) begin
        period_q          <= '0;
        self_test_pulse_o <= 1'b1;
        lfsr_a_q          <= next_lfsr;
        lfsr_b_q          <= force_mismatch_i ? ~next_lfsr : next_lfsr;
        if ((lfsr_a_q != lfsr_b_q) || force_mismatch_i) begin
          latent_fault_o <= 1'b1;
        end
      end else begin
        period_q <= period_q + 1'b1;
      end
    end
  end
endmodule
