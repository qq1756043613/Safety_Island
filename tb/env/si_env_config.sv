class si_env_config extends uvm_object;
  `uvm_object_utils(si_env_config)

  bit timeout_mode[5];
  bit parity_error_mode[5];
  bit [1:0] response_mode[5];
  bit out_of_order_mode;
  bit interleaving_mode;
  bit [63:0] data_seed[5];
  int unsigned response_delay[5];

  function new(string name = "si_env_config");
    super.new(name);
    foreach (timeout_mode[i]) begin
      timeout_mode[i]      = 0;
      parity_error_mode[i] = 0;
      response_mode[i]     = 2'b00;
      data_seed[i]         = 64'h0;
      response_delay[i]    = 2;
    end
    out_of_order_mode = 0;
    interleaving_mode = 0;
  endfunction
endclass
