module reorder_buffer #(
  parameter int DATA_WIDTH = 64,
  parameter int ID_WIDTH   = 5,
  parameter int DEPTH      = 8
) (
  input  logic                  clk_i,
  input  logic                  rst_ni,
  input  logic                  clear_i,
  input  logic                  issue_valid_i,
  input  logic [ID_WIDTH-1:0]   issue_id_i,
  input  logic                  r_valid_i,
  input  logic [ID_WIDTH-1:0]   r_id_i,
  input  logic [DATA_WIDTH-1:0] r_data_i,
  input  logic                  r_last_i,
  output logic                  data_valid_o,
  output logic [ID_WIDTH-1:0]   data_id_o,
  output logic [DATA_WIDTH-1:0] data_o
);
  localparam int PTR_W = $clog2(DEPTH);

  logic [ID_WIDTH-1:0]   order_id_q [DEPTH];
  logic [DATA_WIDTH-1:0] data_q     [DEPTH];
  logic                  valid_q    [DEPTH];
  logic                  complete_q [DEPTH];
  logic [PTR_W-1:0]      head_q;
  logic [PTR_W-1:0]      tail_q;
  integer idx;
  integer hit_idx;

  always_comb begin
    hit_idx = -1;
    for (idx = 0; idx < DEPTH; idx = idx + 1) begin
      if (valid_q[idx] && (order_id_q[idx] == r_id_i)) begin
        hit_idx = idx;
      end
    end
  end

  always_ff @(posedge clk_i) begin
    if (!rst_ni || clear_i) begin
      for (idx = 0; idx < DEPTH; idx = idx + 1) begin
        order_id_q[idx] <= '0;
        data_q[idx]     <= '0;
        valid_q[idx]    <= 1'b0;
        complete_q[idx] <= 1'b0;
      end
      head_q       <= '0;
      tail_q       <= '0;
      data_valid_o <= 1'b0;
      data_id_o    <= '0;
      data_o       <= '0;
    end else begin
      data_valid_o <= 1'b0;

      if (issue_valid_i) begin
        order_id_q[tail_q] <= issue_id_i;
        data_q[tail_q]     <= '0;
        valid_q[tail_q]    <= 1'b1;
        complete_q[tail_q] <= 1'b0;
        tail_q             <= tail_q + 1'b1;
      end

      if (r_valid_i && (hit_idx >= 0)) begin
        data_q[hit_idx] <= data_q[hit_idx] | r_data_i;
        if (r_last_i) begin
          complete_q[hit_idx] <= 1'b1;
        end
      end

      if (valid_q[head_q] && complete_q[head_q]) begin
        data_valid_o       <= 1'b1;
        data_id_o          <= order_id_q[head_q];
        data_o             <= data_q[head_q];
        valid_q[head_q]    <= 1'b0;
        complete_q[head_q] <= 1'b0;
        head_q             <= head_q + 1'b1;
      end
    end
  end
endmodule
