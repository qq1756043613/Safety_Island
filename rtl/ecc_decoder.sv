module ecc_decoder #(
  parameter int DATA_WIDTH = 64
) (
  input  logic [DATA_WIDTH+7:0] encoded_i,
  output logic [DATA_WIDTH-1:0] data_o,
  output logic                  correctable_error_o,
  output logic                  uncorrectable_error_o
);
  function automatic logic is_parity_pos(input int pos);
    is_parity_pos = (pos == 1)  || (pos == 2)  || (pos == 4) ||
                    (pos == 8)  || (pos == 16) || (pos == 32) ||
                    (pos == 64);
  endfunction

  integer pos;
  integer data_idx;
  integer parity_idx;
  logic [6:0] syndrome;
  logic overall_error;
  logic [DATA_WIDTH+7:0] corrected;

  always_comb begin
    syndrome = '0;
    for (parity_idx = 0; parity_idx < 7; parity_idx = parity_idx + 1) begin
      logic parity_value;
      parity_value = 1'b0;
      for (pos = 1; pos <= DATA_WIDTH + 7; pos = pos + 1) begin
        if ((pos & (1 << parity_idx)) != 0) begin
          parity_value ^= encoded_i[pos];
        end
      end
      syndrome[parity_idx] = parity_value;
    end

    overall_error         = ^encoded_i;
    corrected             = encoded_i;
    correctable_error_o   = overall_error;
    uncorrectable_error_o = (!overall_error) && (syndrome != 7'd0);

    if (overall_error && (syndrome != 7'd0) &&
        (syndrome <= DATA_WIDTH + 7)) begin
      corrected[syndrome] = ~corrected[syndrome];
    end

    data_idx = 0;
    data_o   = '0;
    for (pos = 1; pos <= DATA_WIDTH + 7; pos = pos + 1) begin
      if (!is_parity_pos(pos)) begin
        data_o[data_idx] = corrected[pos];
        data_idx++;
      end
    end
  end
endmodule
