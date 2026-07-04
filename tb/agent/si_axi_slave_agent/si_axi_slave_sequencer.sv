class si_axi_slave_sequencer extends uvm_sequencer #(si_cfg_item);
  `uvm_component_utils(si_axi_slave_sequencer)

  function new(string name = "si_axi_slave_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass
