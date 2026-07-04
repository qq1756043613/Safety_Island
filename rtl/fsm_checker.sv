module fsm_checker #(
  parameter int STATE_WIDTH = 3
) (
  input  logic [STATE_WIDTH-1:0] state_i,
  input  logic                   state_valid_i,
  output logic                   illegal_state_o
);
  assign illegal_state_o = !state_valid_i || (^state_i === 1'bx);
endmodule
