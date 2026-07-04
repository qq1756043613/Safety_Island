class si_fault_injection extends uvm_component;
  `uvm_component_utils(si_fault_injection)

  string fault_mode;
  virtual si_status_if status_vif;

  function new(string name = "si_fault_injection", uvm_component parent = null);
    super.new(name, parent);
    fault_mode = "";
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    void'($value$plusargs("SI_FAULT_MODE=%s", fault_mode));
    if (!uvm_config_db#(virtual si_status_if)::get(this, "", "status_vif", status_vif)) begin
      `uvm_fatal(get_type_name(), "Missing si_status_if")
    end
  endfunction

  task run_phase(uvm_phase phase);
    if (fault_mode == "") begin
      return;
    end

    phase.raise_objection(this);
    repeat (50) @(posedge status_vif.clk);

    if (fault_mode == "stuckat_reg") begin
      void'(uvm_hdl_force("top_tb.dut.u_read_scheduler.counter_a_q[0]", 1'b1));
      repeat (20) @(posedge status_vif.clk);
      void'(uvm_hdl_release("top_tb.dut.u_read_scheduler.counter_a_q[0]"));
    end else if (fault_mode == "transient_reg") begin
      void'(uvm_hdl_force("top_tb.dut.u_data_processor.accum_a_q[3]", 1'b1));
      @(posedge status_vif.clk);
      void'(uvm_hdl_release("top_tb.dut.u_data_processor.accum_a_q[3]"));
    end else if (fault_mode == "latent_self_test") begin
      void'(uvm_hdl_force("top_tb.dut.self_test_force_mismatch", 1'b1));
      repeat (1100) @(posedge status_vif.clk);
      void'(uvm_hdl_release("top_tb.dut.self_test_force_mismatch"));
    end

    repeat (100) @(posedge status_vif.clk);
    phase.drop_objection(this);
  endtask
endclass
