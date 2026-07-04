`uvm_analysis_imp_decl(_cfg)

class si_scoreboard extends uvm_scoreboard;
  `uvm_component_utils(si_scoreboard)

  uvm_analysis_imp_cfg #(si_cfg_item, si_scoreboard) cfg_export;
  virtual si_status_if status_vif;
  int unsigned cfg_write_count;
  int unsigned cfg_error_count;
  int unsigned detected_fault_count;

  function new(string name = "si_scoreboard", uvm_component parent = null);
    super.new(name, parent);
    cfg_export = new("cfg_export", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual si_status_if)::get(this, "", "status_vif", status_vif)) begin
      `uvm_fatal(get_type_name(), "Missing si_status_if")
    end
  endfunction

  function void write_cfg(si_cfg_item tr);
    if (tr.is_write) begin
      cfg_write_count++;
    end
    if (tr.resp != 2'b00) begin
      cfg_error_count++;
    end
  endfunction

  task run_phase(uvm_phase phase);
    forever begin
      @(posedge status_vif.clk);
      if (status_vif.fault_detect ||
          status_vif.safety_island_fault_detect ||
          status_vif.safety_island_latent_fault_detect) begin
        detected_fault_count++;
      end
    end
  endtask

  function void report_phase(uvm_phase phase);
    `uvm_info(get_type_name(),
              $sformatf("cfg_writes=%0d cfg_errors=%0d detected_fault_samples=%0d",
                        cfg_write_count, cfg_error_count, detected_fault_count),
              UVM_LOW)
  endfunction
endclass
