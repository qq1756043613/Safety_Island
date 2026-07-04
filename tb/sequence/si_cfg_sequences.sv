class si_base_cfg_sequence extends uvm_sequence #(si_cfg_item);
  `uvm_object_utils(si_base_cfg_sequence)
  `uvm_declare_p_sequencer(si_axi_slave_sequencer)

  function new(string name = "si_base_cfg_sequence");
    super.new(name);
  endfunction

  function automatic bit [7:0] crc8(input bit [76:0] payload);
    bit [7:0] crc;
    bit feedback;
    crc = 8'hff;
    for (int i = 76; i >= 0; i--) begin
      feedback = crc[7] ^ payload[i];
      crc = {crc[6:0], 1'b0};
      if (feedback) begin
        crc ^= 8'h07;
      end
    end
    return crc;
  endfunction

  task automatic raw_write(input bit [31:0] addr, input bit [63:0] data,
                           output bit [1:0] resp);
    si_cfg_item tr;
    tr = si_cfg_item::type_id::create("raw_write_tr");
    tr.is_write = 1'b1;
    tr.addr     = addr;
    tr.data     = data;
    start_item(tr);
    finish_item(tr);
    resp = tr.resp;
  endtask

  task automatic raw_read(input bit [31:0] addr, output bit [63:0] data,
                          output bit [1:0] resp);
    si_cfg_item tr;
    tr = si_cfg_item::type_id::create("raw_read_tr");
    tr.is_write = 1'b0;
    tr.addr     = addr;
    start_item(tr);
    finish_item(tr);
    data = tr.read_data;
    resp = tr.resp;
  endtask

  task automatic protected_write(input bit [31:0] addr, input bit [63:0] data,
                                 output bit [1:0] resp);
    bit [7:0] crc;
    bit [63:0] protect_data;
    bit [1:0] protect_resp;

    crc = crc8({addr[15:3], data});
    protect_data = {40'd0, crc, 3'd0, addr[15:3]};
    raw_write(32'h0000_0030, protect_data, protect_resp);
    raw_write(addr, data, resp);
  endtask

  task automatic configure_defaults(bit [63:0] mask_value = 64'hffff_ffff_ffff_ffff,
                                    bit enable_self_test = 0);
    bit [1:0] resp;
    for (int m = 0; m < 5; m++) begin
      protected_write(32'h0000_0100 + (m * 8),
                      {1'b1, 31'd0, 32'h1000_0000 + (m << 20)}, resp);
      protected_write(32'h0000_0200 + (m * 64 * 8),
                      {1'b1, 21'd0, 2'b01, 4'd0, 4'd0, 32'd0}, resp);
      protected_write(32'h0000_1000 + (m * 64 * 8), mask_value, resp);
    end
    protected_write(32'h0000_0008, 64'd12, resp);
    protected_write(32'h0000_0010, 64'd48, resp);
    protected_write(32'h0000_0000, {60'd0, 1'b0, 1'b1, enable_self_test, 1'b1}, resp);
  endtask
endclass

class si_smoke_sequence extends si_base_cfg_sequence;
  `uvm_object_utils(si_smoke_sequence)
  function new(string name = "si_smoke_sequence");
    super.new(name);
  endfunction
  task body();
    configure_defaults(64'h0, 0);
  endtask
endclass

class si_normal_sequence extends si_base_cfg_sequence;
  `uvm_object_utils(si_normal_sequence)
  function new(string name = "si_normal_sequence");
    super.new(name);
  endfunction
  task body();
    configure_defaults(64'hffff_ffff_ffff_ffff, 1);
  endtask
endclass

class si_bad_crc_sequence extends si_base_cfg_sequence;
  `uvm_object_utils(si_bad_crc_sequence)
  function new(string name = "si_bad_crc_sequence");
    super.new(name);
  endfunction
  task body();
    bit [1:0] resp;
    raw_write(32'h0000_0030, 64'h0000_0000_00aa_0000, resp);
    raw_write(32'h0000_0008, 64'd20, resp);
  endtask
endclass
