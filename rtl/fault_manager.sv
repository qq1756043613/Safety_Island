module fault_manager (
  input  logic clk_i,
  input  logic rst_ni,
  input  logic clear_i,
  input  logic system_fault_i,
  input  logic island_fault_i,
  input  logic latent_fault_i,
  output logic fault_detect_o,
  output logic safety_island_fault_detect_o,
  output logic safety_island_latent_fault_detect_o
);
  always_ff @(posedge clk_i) begin
    if (!rst_ni) begin
      fault_detect_o                      <= 1'b0;
      safety_island_fault_detect_o        <= 1'b0;
      safety_island_latent_fault_detect_o <= 1'b0;
    end else if (clear_i) begin
      fault_detect_o                      <= 1'b0;
      safety_island_fault_detect_o        <= 1'b0;
      safety_island_latent_fault_detect_o <= 1'b0;
    end else begin
      fault_detect_o                      <= fault_detect_o || system_fault_i;
      safety_island_fault_detect_o        <= safety_island_fault_detect_o ||
                                             island_fault_i;
      safety_island_latent_fault_detect_o <= safety_island_latent_fault_detect_o ||
                                             latent_fault_i;
    end
  end
endmodule
