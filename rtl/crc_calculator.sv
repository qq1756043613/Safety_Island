module crc_calculator #(
  parameter int WIDTH = 77
) (
  input  logic [WIDTH-1:0] data_i,
  output logic [7:0]       crc_o
);
  integer bit_idx;
  logic [7:0] crc_next;

  always_comb begin
    crc_next = 8'hff;
    for (bit_idx = WIDTH - 1; bit_idx >= 0; bit_idx = bit_idx - 1) begin
      logic feedback;
      feedback = crc_next[7] ^ data_i[bit_idx];
      crc_next = {crc_next[6:0], 1'b0};
      if (feedback) begin
        crc_next ^= 8'h07;
      end
    end
    crc_o = crc_next;
  end
endmodule
