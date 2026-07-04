class si_axi_slave_driver extends uvm_driver #(si_cfg_item);
  `uvm_component_utils(si_axi_slave_driver)

  virtual si_cfg_axi_if vif;
  uvm_analysis_port #(si_cfg_item) ap;

  function new(string name = "si_axi_slave_driver", uvm_component parent = null);
    super.new(name, parent);
    ap = new("ap", this);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual si_cfg_axi_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_type_name(), "Missing si_cfg_axi_if")
    end
  endfunction

  task run_phase(uvm_phase phase);
    si_cfg_item tr;
    vif.init_master();
    wait (vif.rst_n);
    forever begin
      seq_item_port.get_next_item(tr);
      if (tr.is_write) begin
        vif.axi_write(tr.addr, tr.data, tr.resp);
      end else begin
        vif.axi_read(tr.addr, tr.read_data, tr.resp);
      end
      ap.write(tr);
      seq_item_port.item_done();
    end
  endtask
endclass
