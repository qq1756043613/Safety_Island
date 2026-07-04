module cfg_register_file #(
  parameter int MASTER_NUM = safety_island_pkg::SI_MASTER_NUM,
  parameter int OFFSET_NUM = safety_island_pkg::SI_OFFSET_NUM,
  parameter int ADDR_WIDTH = axi4_types_pkg::AXI_ADDR_WIDTH,
  parameter int DATA_WIDTH = axi4_types_pkg::AXI_DATA_WIDTH,
  parameter int CFG_WORDS  = safety_island_pkg::SI_CFG_WORDS
) (
  input  logic clk_i,
  input  logic rst_ni,

  input  logic                  cfg_wr_en_i,
  input  logic [ADDR_WIDTH-1:0] cfg_wr_addr_i,
  input  logic [DATA_WIDTH-1:0] cfg_wr_data_i,
  output logic                  cfg_wr_error_o,

  input  logic                  cfg_rd_en_i,
  input  logic [ADDR_WIDTH-1:0] cfg_rd_addr_i,
  output logic [DATA_WIDTH-1:0] cfg_rd_data_o,
  output logic                  cfg_rd_error_o,

  input  logic [2:0]            fault_status_i,
  output logic                  module_enable_o,
  output logic                  self_test_enable_o,
  output logic                  parity_enable_o,
  output logic                  clear_faults_o,
  output logic [31:0]           read_interval_o,
  output logic [15:0]           timeout_limit_o,
  output logic [MASTER_NUM-1:0] master_enable_o,
  output logic [ADDR_WIDTH-1:0] base_addr_o   [MASTER_NUM],
  output logic [ADDR_WIDTH-1:0] offset_addr_o [MASTER_NUM][OFFSET_NUM],
  output logic [DATA_WIDTH-1:0] mask_o        [MASTER_NUM][OFFSET_NUM],
  output logic [3:0]            burst_len_o   [MASTER_NUM][OFFSET_NUM],
  output logic [1:0]            burst_type_o  [MASTER_NUM][OFFSET_NUM],
  output logic                  offset_enable_o [MASTER_NUM][OFFSET_NUM],
  output logic                  illegal_config_fault_o,
  output logic                  ecc_uncorrectable_fault_o,
  output logic [15:0]           ecc_correctable_count_o
);
  import safety_island_pkg::*;

  logic [DATA_WIDTH+7:0] cfg_mem_ecc_q [CFG_WORDS];
  logic [12:0] protect_word_q;
  logic [7:0]  protect_crc_q;
  logic        protect_valid_q;
  logic [7:0]  write_crc;
  logic [DATA_WIDTH+7:0] write_ecc;
  logic [DATA_WIDTH-1:0] read_ecc_data;
  logic                  read_ecc_correctable;
  logic                  read_ecc_uncorrectable;

  logic [15:0] wr_word;
  logic [15:0] rd_word;
  logic [15:0] rd_word_safe;
  logic        wr_is_protect;
  logic        wr_is_known;
  logic        wr_crc_ok;
  logic        wr_allowed;
  logic        rd_is_known;
  integer      m;
  integer      o;
  integer      mem_idx;

  assign wr_word       = si_word_addr(cfg_wr_addr_i);
  assign rd_word       = si_word_addr(cfg_rd_addr_i);
  assign rd_word_safe  = (rd_word < CFG_WORDS) ? rd_word : 16'd0;
  assign wr_is_protect = (wr_word == SI_WORD_PROTECT);
  assign wr_is_known   = wr_is_protect ||
                         (wr_word == SI_WORD_CONTROL) ||
                         (wr_word == SI_WORD_READ_INTERVAL) ||
                         (wr_word == SI_WORD_TIMEOUT) ||
                         si_is_base_word(wr_word) ||
                         si_is_offset_word(wr_word) ||
                         si_is_mask_word(wr_word);
  assign rd_is_known   = (rd_word == SI_WORD_CONTROL) ||
                         (rd_word == SI_WORD_READ_INTERVAL) ||
                         (rd_word == SI_WORD_TIMEOUT) ||
                         (rd_word == SI_WORD_STATUS) ||
                         (rd_word == SI_WORD_ECC_COUNT) ||
                         (rd_word == SI_WORD_PROTECT) ||
                         si_is_base_word(rd_word) ||
                         si_is_offset_word(rd_word) ||
                         si_is_mask_word(rd_word);

  crc_calculator #(
    .WIDTH(77)
  ) u_write_crc (
    .data_i({cfg_wr_addr_i[15:3], cfg_wr_data_i}),
    .crc_o(write_crc)
  );

  assign wr_crc_ok  = protect_valid_q &&
                      (protect_word_q == cfg_wr_addr_i[15:3]) &&
                      (protect_crc_q == write_crc);
  assign wr_allowed = wr_is_protect || (wr_is_known && wr_crc_ok);
  assign cfg_wr_error_o = cfg_wr_en_i && !wr_allowed;

  ecc_encoder #(
    .DATA_WIDTH(DATA_WIDTH)
  ) u_write_ecc (
    .data_i(cfg_wr_data_i),
    .encoded_o(write_ecc)
  );

  ecc_decoder #(
    .DATA_WIDTH(DATA_WIDTH)
  ) u_read_ecc (
    .encoded_i(cfg_mem_ecc_q[rd_word_safe]),
    .data_o(read_ecc_data),
    .correctable_error_o(read_ecc_correctable),
    .uncorrectable_error_o(read_ecc_uncorrectable)
  );

  always_ff @(posedge clk_i) begin
    int rel_word_ff;
    int master_idx_ff;
    int offset_idx_ff;

    if (!rst_ni) begin
      module_enable_o            <= 1'b0;
      self_test_enable_o         <= 1'b0;
      parity_enable_o            <= 1'b1;
      clear_faults_o             <= 1'b0;
      read_interval_o            <= 32'd100;
      timeout_limit_o            <= 16'd64;
      master_enable_o            <= '1;
      protect_word_q             <= '0;
      protect_crc_q              <= '0;
      protect_valid_q            <= 1'b0;
      illegal_config_fault_o     <= 1'b0;
      ecc_uncorrectable_fault_o  <= 1'b0;
      ecc_correctable_count_o    <= '0;

      for (mem_idx = 0; mem_idx < CFG_WORDS; mem_idx = mem_idx + 1) begin
        cfg_mem_ecc_q[mem_idx] <= '0;
      end

      for (m = 0; m < MASTER_NUM; m = m + 1) begin
        base_addr_o[m] <= 32'h1000_0000 + (m[31:0] << 20);
        for (o = 0; o < OFFSET_NUM; o = o + 1) begin
          offset_addr_o[m][o]   <= o[31:0] << 3;
          mask_o[m][o]          <= '1;
          burst_len_o[m][o]     <= 4'd0;
          burst_type_o[m][o]    <= axi4_types_pkg::AXI_BURST_INCR;
          offset_enable_o[m][o] <= (o == 0);
        end
      end
    end else begin
      clear_faults_o <= 1'b0;

      if (cfg_rd_en_i && read_ecc_correctable) begin
        ecc_correctable_count_o <= ecc_correctable_count_o + 1'b1;
      end
      if (cfg_rd_en_i && read_ecc_uncorrectable) begin
        ecc_uncorrectable_fault_o <= 1'b1;
      end

      if (cfg_wr_en_i) begin
        if (wr_is_protect) begin
          protect_word_q  <= cfg_wr_data_i[12:0];
          protect_crc_q   <= cfg_wr_data_i[23:16];
          protect_valid_q <= 1'b1;
        end else begin
          protect_valid_q <= 1'b0;

          if (!wr_allowed) begin
            illegal_config_fault_o <= 1'b1;
          end else begin
            cfg_mem_ecc_q[wr_word] <= write_ecc;

            if (wr_word == SI_WORD_CONTROL) begin
              module_enable_o    <= cfg_wr_data_i[0];
              self_test_enable_o <= cfg_wr_data_i[1];
              parity_enable_o    <= cfg_wr_data_i[2];
              clear_faults_o     <= cfg_wr_data_i[3];
              if (cfg_wr_data_i[3]) begin
                illegal_config_fault_o    <= 1'b0;
                ecc_uncorrectable_fault_o <= 1'b0;
              end
            end else if (wr_word == SI_WORD_READ_INTERVAL) begin
              read_interval_o <= cfg_wr_data_i[31:0];
              if (cfg_wr_data_i[31:0] == 32'd0) begin
                illegal_config_fault_o <= 1'b1;
              end
            end else if (wr_word == SI_WORD_TIMEOUT) begin
              timeout_limit_o <= cfg_wr_data_i[15:0];
              if (cfg_wr_data_i[15:0] == 16'd0) begin
                illegal_config_fault_o <= 1'b1;
              end
            end else if (si_is_base_word(wr_word)) begin
              master_idx_ff = wr_word - SI_WORD_BASE_START;
              base_addr_o[master_idx_ff]     <= cfg_wr_data_i[31:0];
              master_enable_o[master_idx_ff] <= cfg_wr_data_i[63];
            end else if (si_is_offset_word(wr_word)) begin
              rel_word_ff   = wr_word - SI_WORD_OFFSET_START;
              master_idx_ff = rel_word_ff / OFFSET_NUM;
              offset_idx_ff = rel_word_ff % OFFSET_NUM;

              offset_addr_o[master_idx_ff][offset_idx_ff]   <= cfg_wr_data_i[31:0];
              burst_len_o[master_idx_ff][offset_idx_ff]     <= cfg_wr_data_i[35:32];
              burst_type_o[master_idx_ff][offset_idx_ff]    <= cfg_wr_data_i[41:40];
              offset_enable_o[master_idx_ff][offset_idx_ff] <= cfg_wr_data_i[63];

              if ((cfg_wr_data_i[41:40] != axi4_types_pkg::AXI_BURST_INCR) &&
                  (cfg_wr_data_i[41:40] != axi4_types_pkg::AXI_BURST_WRAP)) begin
                illegal_config_fault_o <= 1'b1;
              end
            end else if (si_is_mask_word(wr_word)) begin
              rel_word_ff   = wr_word - SI_WORD_MASK_START;
              master_idx_ff = rel_word_ff / OFFSET_NUM;
              offset_idx_ff = rel_word_ff % OFFSET_NUM;
              mask_o[master_idx_ff][offset_idx_ff] <= cfg_wr_data_i;
            end
          end
        end
      end
    end
  end

  always_comb begin
    int rel_word_comb;
    int master_idx_comb;
    int offset_idx_comb;

    cfg_rd_error_o = !rd_is_known;
    cfg_rd_data_o  = read_ecc_data;

    if (rd_word == SI_WORD_CONTROL) begin
      cfg_rd_data_o = {60'd0, clear_faults_o, parity_enable_o,
                       self_test_enable_o, module_enable_o};
    end else if (rd_word == SI_WORD_READ_INTERVAL) begin
      cfg_rd_data_o = {32'd0, read_interval_o};
    end else if (rd_word == SI_WORD_TIMEOUT) begin
      cfg_rd_data_o = {48'd0, timeout_limit_o};
    end else if (rd_word == SI_WORD_STATUS) begin
      cfg_rd_data_o = {45'd0, ecc_uncorrectable_fault_o,
                       illegal_config_fault_o, ecc_correctable_count_o,
                       fault_status_i};
    end else if (rd_word == SI_WORD_ECC_COUNT) begin
      cfg_rd_data_o = {48'd0, ecc_correctable_count_o};
    end else if (rd_word == SI_WORD_PROTECT) begin
      cfg_rd_data_o = {40'd0, protect_crc_q, 3'd0, protect_word_q};
    end else if (si_is_base_word(rd_word)) begin
      master_idx_comb = rd_word - SI_WORD_BASE_START;
      cfg_rd_data_o = {master_enable_o[master_idx_comb], 31'd0,
                       base_addr_o[master_idx_comb]};
    end else if (si_is_offset_word(rd_word)) begin
      rel_word_comb   = rd_word - SI_WORD_OFFSET_START;
      master_idx_comb = rel_word_comb / OFFSET_NUM;
      offset_idx_comb = rel_word_comb % OFFSET_NUM;
      cfg_rd_data_o = {offset_enable_o[master_idx_comb][offset_idx_comb],
                       21'd0,
                       burst_type_o[master_idx_comb][offset_idx_comb],
                       4'd0,
                       burst_len_o[master_idx_comb][offset_idx_comb],
                       offset_addr_o[master_idx_comb][offset_idx_comb]};
    end else if (si_is_mask_word(rd_word)) begin
      rel_word_comb   = rd_word - SI_WORD_MASK_START;
      master_idx_comb = rel_word_comb / OFFSET_NUM;
      offset_idx_comb = rel_word_comb % OFFSET_NUM;
      cfg_rd_data_o = mask_o[master_idx_comb][offset_idx_comb];
    end
  end
endmodule
