class si_axi_slave_monitor extends uvm_monitor;
  `uvm_component_utils(si_axi_slave_monitor)

  virtual si_cfg_axi_if vif;
  uvm_analysis_port #(si_cfg_item) ap;

  function new(string name = "si_axi_slave_monitor", uvm_component parent = null);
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
    forever begin
      @(posedge vif.clk);
      if (vif.awvalid && vif.awready && vif.wvalid && vif.wready) begin
        tr = si_cfg_item::type_id::create("tr", this);
        tr.is_write = 1'b1;
        tr.addr     = vif.awaddr;
        tr.data     = vif.wdata;
        ap.write(tr);
      end
    end
  endtask
endclass
