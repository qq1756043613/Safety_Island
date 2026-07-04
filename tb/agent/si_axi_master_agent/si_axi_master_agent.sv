class si_axi_master_agent extends uvm_component;
  `uvm_component_utils(si_axi_master_agent)

  virtual si_mon_axi_if vif;
  int unsigned master_id;
  bit timeout_mode;
  bit parity_error_mode;
  bit out_of_order_mode;
  bit interleaving_mode;
  bit [1:0] response_mode;
  bit [63:0] data_seed;
  int unsigned response_delay;

  function new(string name = "si_axi_master_agent", uvm_component parent = null);
    super.new(name, parent);
    master_id          = 0;
    timeout_mode       = 0;
    parity_error_mode  = 0;
    out_of_order_mode  = 0;
    interleaving_mode  = 0;
    response_mode      = 2'b00;
    data_seed          = 64'h0;
    response_delay     = 2;
  endfunction

  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if (!uvm_config_db#(virtual si_mon_axi_if)::get(this, "", "vif", vif)) begin
      `uvm_fatal(get_type_name(), "Missing si_mon_axi_if")
    end
    void'(uvm_config_db#(int unsigned)::get(this, "", "master_id", master_id));
    void'(uvm_config_db#(bit)::get(this, "", "timeout_mode", timeout_mode));
    void'(uvm_config_db#(bit)::get(this, "", "parity_error_mode", parity_error_mode));
    void'(uvm_config_db#(bit)::get(this, "", "out_of_order_mode", out_of_order_mode));
    void'(uvm_config_db#(bit)::get(this, "", "interleaving_mode", interleaving_mode));
    void'(uvm_config_db#(bit [1:0])::get(this, "", "response_mode", response_mode));
    void'(uvm_config_db#(bit [63:0])::get(this, "", "data_seed", data_seed));
    void'(uvm_config_db#(int unsigned)::get(this, "", "response_delay", response_delay));
  endfunction

  task automatic send_read_response(bit [4:0] id,
                                    bit [3:0] len,
                                    bit [31:0] addr);
    int unsigned delay_cycles;
    bit [63:0] beat_data;
    bit parity;

    if (timeout_mode) begin
      return;
    end

    delay_cycles = response_delay;
    if (out_of_order_mode) begin
      delay_cycles = response_delay + (7 - id[2:0]);
    end

    repeat (delay_cycles) @(posedge vif.clk);

    for (int beat = 0; beat <= len; beat++) begin
      beat_data = data_seed ^ {24'd0, master_id[7:0], addr[15:0], beat[15:0]};
      vif.rid    <= id;
      vif.rdata  <= beat_data;
      vif.rresp  <= response_mode;
      vif.rlast  <= (beat == len);
      parity     = ^{id, beat_data, response_mode, (beat == len)};
      vif.rparity <= parity_error_mode ? ~parity : parity;
      vif.rvalid <= 1'b1;
      do begin
        @(posedge vif.clk);
      end while (!vif.rready);
      if (!interleaving_mode) begin
        vif.rvalid <= 1'b0;
        @(posedge vif.clk);
      end
    end

    vif.rvalid <= 1'b0;
    vif.rlast  <= 1'b0;
  endtask

  task run_phase(uvm_phase phase);
    vif.init_slave();
    wait (vif.rst_n);
    forever begin
      @(posedge vif.clk);
      vif.arready <= 1'b1;
      if (vif.arvalid && vif.arready) begin
        fork
          begin
            automatic bit [4:0] cap_id = vif.arid;
            automatic bit [3:0] cap_len = vif.arlen;
            automatic bit [31:0] cap_addr = vif.araddr;
            send_read_response(cap_id, cap_len, cap_addr);
          end
        join_none
      end
    end
  endtask
endclass
