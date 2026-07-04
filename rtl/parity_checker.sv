module parity_checker #(
  parameter int WIDTH = 64
) (
  input  logic [WIDTH-1:0] data_i,
  input  logic             parity_i,
  input  logic             valid_i,
  output logic             parity_o,
  output logic             parity_error_o
);
  assign parity_o       = ^data_i;
  assign parity_error_o = valid_i && ((^data_i) != parity_i);
endmodule
