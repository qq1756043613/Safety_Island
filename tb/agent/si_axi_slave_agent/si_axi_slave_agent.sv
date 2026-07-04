class si_axi_slave_agent extends uvm_agent;
  `uvm_component_utils(si_axi_slave_agent)

  si_axi_slave_sequencer sqr;
  si_axi_slave_driver    drv;
  si_axi_slave_monitor   mon;

  function new(string name = "si_axi_slave_agent", uvm_component parent = null);
    super.new(name, parent);
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    sqr = si_axi_slave_sequencer::type_id::create("sqr", this);
    drv = si_axi_slave_driver::type_id::create("drv", this);
    mon = si_axi_slave_monitor::type_id::create("mon", this);
  endfunction

  function void connect_phase(uvm_phase phase);
    drv.seq_item_port.connect(sqr.seq_item_export);
  endfunction
endclass
