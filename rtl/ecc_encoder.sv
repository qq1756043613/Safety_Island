module ecc_encoder #(
  parameter int DATA_WIDTH = 64
) (
  input  logic [DATA_WIDTH-1:0] data_i,
  output logic [DATA_WIDTH+7:0] encoded_o
);
  function automatic logic is_parity_pos(input int pos);
    is_parity_pos = (pos == 1)  || (pos == 2)  || (pos == 4) ||
                    (pos == 8)  || (pos == 16) || (pos == 32) ||
                    (pos == 64);
  endfunction

  integer pos;
  integer data_idx;
  integer parity_idx;
  logic [DATA_WIDTH+7:1] code;

  always_comb begin
    code = '0;
    data_idx = 0;
    for (pos = 1; pos <= DATA_WIDTH + 7; pos = pos + 1) begin
      if (!is_parity_pos(pos)) begin
        code[pos] = data_i[data_idx];
        data_idx++;
      end
    end

    for (parity_idx = 0; parity_idx < 7; parity_idx = parity_idx + 1) begin
      logic parity_value;
      parity_value = 1'b0;
      for (pos = 1; pos <= DATA_WIDTH + 7; pos = pos + 1) begin
        if ((pos & (1 << parity_idx)) != 0) begin
          parity_value ^= code[pos];
        end
      end
      code[1 << parity_idx] = parity_value;
    end

    encoded_o[DATA_WIDTH+7:1] = code;
    encoded_o[0]              = ^code;
  end
endmodule
