class si_virtual_sequencer extends uvm_sequencer;
  `uvm_component_utils(si_virtual_sequencer)

  si_axi_slave_sequencer cfg_sqr;

  function new(string name = "si_virtual_sequencer", uvm_component parent = null);
    super.new(name, parent);
  endfunction
endclass
