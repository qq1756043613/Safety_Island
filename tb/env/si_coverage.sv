class si_coverage extends uvm_subscriber #(si_cfg_item);
  `uvm_component_utils(si_coverage)

  bit is_write_cp;
  bit [15:0] addr_word_cp;
  bit [1:0] resp_cp;

  covergroup cfg_cg;
    option.per_instance = 1;
    cp_is_write: coverpoint is_write_cp;
    cp_addr: coverpoint addr_word_cp {
      bins control = {16'h0000};
      bins interval = {16'h0001};
      bins timeout = {16'h0002};
      bins base[] = {[16'h0020:16'h0024]};
      bins offset = {[16'h0040:16'h017f]};
      bins mask = {[16'h0200:16'h033f]};
    }
    cp_resp: coverpoint resp_cp;
  endgroup

  function new(string name = "si_coverage", uvm_component parent = null);
    super.new(name, parent);
    cfg_cg = new();
  endfunction

  function void write(si_cfg_item t);
    is_write_cp  = t.is_write;
    addr_word_cp = t.addr[18:3];
    resp_cp      = t.resp;
    cfg_cg.sample();
  endfunction
endclass
