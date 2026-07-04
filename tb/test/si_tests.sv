class si_base_test extends uvm_test;
  `uvm_component_utils(si_base_test)

  si_env env;
  si_env_config cfg;
  si_fault_injection fault_injection;

  function new(string name = "si_base_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  virtual function void configure_env();
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    cfg = si_env_config::type_id::create("cfg");
    configure_env();
    uvm_config_db#(si_env_config)::set(this, "env", "cfg", cfg);
    env = si_env::type_id::create("env", this);
    fault_injection = si_fault_injection::type_id::create("fault_injection", this);
  endfunction

  virtual task run_cfg_sequence(uvm_sequence #(si_cfg_item) seq);
    seq.start(env.vseqr.cfg_sqr);
  endtask
endclass

class si_smoke_test extends si_base_test;
  `uvm_component_utils(si_smoke_test)
  function new(string name = "si_smoke_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  function void configure_env();
    foreach (cfg.data_seed[i]) cfg.data_seed[i] = 64'h0;
  endfunction
  task run_phase(uvm_phase phase);
    si_smoke_sequence seq;
    phase.raise_objection(this);
    seq = si_smoke_sequence::type_id::create("seq");
    run_cfg_sequence(seq);
    #2000ns;
    phase.drop_objection(this);
  endtask
endclass

class si_config_test extends si_base_test;
  `uvm_component_utils(si_config_test)
  function new(string name = "si_config_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  task run_phase(uvm_phase phase);
    si_bad_crc_sequence bad_seq;
    si_smoke_sequence good_seq;
    phase.raise_objection(this);
    bad_seq = si_bad_crc_sequence::type_id::create("bad_seq");
    good_seq = si_smoke_sequence::type_id::create("good_seq");
    run_cfg_sequence(bad_seq);
    run_cfg_sequence(good_seq);
    #1000ns;
    phase.drop_objection(this);
  endtask
endclass

class si_normal_op_test extends si_base_test;
  `uvm_component_utils(si_normal_op_test)
  function new(string name = "si_normal_op_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  function void configure_env();
    foreach (cfg.data_seed[i]) cfg.data_seed[i] = 64'h1000_0000_0000_0000 | i;
  endfunction
  task run_phase(uvm_phase phase);
    si_normal_sequence seq;
    phase.raise_objection(this);
    seq = si_normal_sequence::type_id::create("seq");
    run_cfg_sequence(seq);
    #2500ns;
    phase.drop_objection(this);
  endtask
endclass

class si_timeout_test extends si_normal_op_test;
  `uvm_component_utils(si_timeout_test)
  function new(string name = "si_timeout_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  function void configure_env();
    super.configure_env();
    cfg.timeout_mode[2] = 1;
  endfunction
endclass

class si_error_resp_test extends si_normal_op_test;
  `uvm_component_utils(si_error_resp_test)
  function new(string name = "si_error_resp_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  function void configure_env();
    super.configure_env();
    cfg.response_mode[1] = 2'b10;
  endfunction
endclass

class si_stress_test extends si_normal_op_test;
  `uvm_component_utils(si_stress_test)
  function new(string name = "si_stress_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  function void configure_env();
    super.configure_env();
    cfg.out_of_order_mode = 1;
    cfg.interleaving_mode = 1;
    foreach (cfg.response_delay[i]) cfg.response_delay[i] = i + 1;
  endfunction
endclass

class si_out_of_order_test extends si_stress_test;
  `uvm_component_utils(si_out_of_order_test)
  function new(string name = "si_out_of_order_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass

class si_interleaving_test extends si_stress_test;
  `uvm_component_utils(si_interleaving_test)
  function new(string name = "si_interleaving_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass

class si_parity_error_test extends si_normal_op_test;
  `uvm_component_utils(si_parity_error_test)
  function new(string name = "si_parity_error_test", uvm_component parent = null);
    super.new(name, parent);
  endfunction
  function void configure_env();
    super.configure_env();
    cfg.parity_error_mode[0] = 1;
  endfunction
endclass

class si_stuckat_campaign extends si_normal_op_test;
  `uvm_component_utils(si_stuckat_campaign)
  function new(string name = "si_stuckat_campaign", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass

class si_transient_campaign extends si_normal_op_test;
  `uvm_component_utils(si_transient_campaign)
  function new(string name = "si_transient_campaign", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass
