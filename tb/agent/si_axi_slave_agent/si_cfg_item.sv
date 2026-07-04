class si_cfg_item extends uvm_sequence_item;
  rand bit        is_write;
  rand bit [31:0] addr;
  rand bit [63:0] data;
       bit [63:0] read_data;
       bit [1:0]  resp;

  `uvm_object_utils_begin(si_cfg_item)
    `uvm_field_int(is_write, UVM_ALL_ON)
    `uvm_field_int(addr,     UVM_ALL_ON)
    `uvm_field_int(data,     UVM_ALL_ON)
    `uvm_field_int(read_data,UVM_ALL_ON)
    `uvm_field_int(resp,     UVM_ALL_ON)
  `uvm_object_utils_end

  function new(string name = "si_cfg_item");
    super.new(name);
  endfunction
endclass
