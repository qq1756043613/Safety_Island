class si_env extends uvm_env;
  `uvm_component_utils(si_env)

  si_env_config cfg;
  si_axi_slave_agent cfg_agent;
  si_axi_master_agent master_agent[5];
  si_virtual_sequencer vseqr;
  si_scoreboard scoreboard;
  si_coverage coverage;

  function new(string name = "si_env", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(si_env_config)::get(this, "", "cfg", cfg)) begin
      cfg = si_env_config::type_id::create("cfg");
    end

    cfg_agent  = si_axi_slave_agent::type_id::create("cfg_agent", this);
    vseqr      = si_virtual_sequencer::type_id::create("vseqr", this);
    scoreboard = si_scoreboard::type_id::create("scoreboard", this);
    coverage   = si_coverage::type_id::create("coverage", this);

    for (int i = 0; i < 5; i++) begin
      uvm_config_db#(int unsigned)::set(this, $sformatf("master_agent%0d", i),
                                        "master_id", i);
      uvm_config_db#(bit)::set(this, $sformatf("master_agent%0d", i),
                               "timeout_mode", cfg.timeout_mode[i]);
      uvm_config_db#(bit)::set(this, $sformatf("master_agent%0d", i),
                               "parity_error_mode", cfg.parity_error_mode[i]);
      uvm_config_db#(bit)::set(this, $sformatf("master_agent%0d", i),
                               "out_of_order_mode", cfg.out_of_order_mode);
      uvm_config_db#(bit)::set(this, $sformatf("master_agent%0d", i),
                               "interleaving_mode", cfg.interleaving_mode);
      uvm_config_db#(bit [1:0])::set(this, $sformatf("master_agent%0d", i),
                                     "response_mode", cfg.response_mode[i]);
      uvm_config_db#(bit [63:0])::set(this, $sformatf("master_agent%0d", i),
                                      "data_seed", cfg.data_seed[i]);
      uvm_config_db#(int unsigned)::set(this, $sformatf("master_agent%0d", i),
                                        "response_delay", cfg.response_delay[i]);
      master_agent[i] = si_axi_master_agent::type_id::create(
        $sformatf("master_agent%0d", i), this);
    end
  endfunction

  function void connect_phase(uvm_phase phase);
    vseqr.cfg_sqr = cfg_agent.sqr;
    cfg_agent.drv.ap.connect(scoreboard.cfg_export);
    cfg_agent.drv.ap.connect(coverage.analysis_export);
  endfunction
endclass
