module timeout_monitor #(
  parameter int COUNTER_WIDTH = 16
) (
  input  logic                     clk_i,
  input  logic                     rst_ni,
  input  logic                     start_i,
  input  logic                     done_i,
  input  logic [COUNTER_WIDTH-1:0] limit_i,
  output logic                     active_o,
  output logic                     timeout_fault_o
);
  logic [COUNTER_WIDTH-1:0] counter_q;

  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      active_o         <= 1'b0;
      timeout_fault_o  <= 1'b0;
      counter_q        <= '0;
    end else begin
      timeout_fault_o <= 1'b0;

      if (start_i) begin
        active_o  <= 1'b1;
        counter_q <= '0;
      end else if (done_i) begin
        active_o  <= 1'b0;
        counter_q <= '0;
      end else if (active_o) begin
        counter_q <= counter_q + 1'b1;
        if (counter_q >= limit_i) begin
          timeout_fault_o <= 1'b1;
          active_o        <= 1'b0;
          counter_q       <= '0;
        end
      end
    end
  end
endmodule
