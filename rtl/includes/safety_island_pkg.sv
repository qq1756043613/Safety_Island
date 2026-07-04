package safety_island_pkg;
  import axi4_types_pkg::*;

  parameter int SI_MASTER_NUM        = 5;
  parameter int SI_OFFSET_NUM        = 64;
  parameter int SI_OUTSTANDING_DEPTH = 8;
  parameter int SI_MAX_BURST_LEN     = 16;
  parameter int SI_CFG_WORDS         = 1024;

  parameter logic [31:0] SI_REG_CONTROL      = 32'h0000_0000;
  parameter logic [31:0] SI_REG_READ_INTERVAL= 32'h0000_0008;
  parameter logic [31:0] SI_REG_TIMEOUT      = 32'h0000_0010;
  parameter logic [31:0] SI_REG_STATUS       = 32'h0000_0018;
  parameter logic [31:0] SI_REG_ECC_COUNT    = 32'h0000_0020;
  parameter logic [31:0] SI_REG_PROTECT      = 32'h0000_0030;
  parameter logic [31:0] SI_REG_BASE_START   = 32'h0000_0100;
  parameter logic [31:0] SI_REG_OFFSET_START = 32'h0000_0200;
  parameter logic [31:0] SI_REG_MASK_START   = 32'h0000_1000;

  parameter int SI_WORD_CONTROL       = SI_REG_CONTROL[15:3];
  parameter int SI_WORD_READ_INTERVAL = SI_REG_READ_INTERVAL[15:3];
  parameter int SI_WORD_TIMEOUT       = SI_REG_TIMEOUT[15:3];
  parameter int SI_WORD_STATUS        = SI_REG_STATUS[15:3];
  parameter int SI_WORD_ECC_COUNT     = SI_REG_ECC_COUNT[15:3];
  parameter int SI_WORD_PROTECT       = SI_REG_PROTECT[15:3];
  parameter int SI_WORD_BASE_START    = SI_REG_BASE_START[15:3];
  parameter int SI_WORD_OFFSET_START  = SI_REG_OFFSET_START[15:3];
  parameter int SI_WORD_MASK_START    = SI_REG_MASK_START[15:3];

  typedef enum logic [2:0] {
    SI_FSM_IDLE  = 3'd0,
    SI_FSM_SCAN  = 3'd1,
    SI_FSM_WAIT  = 3'd2,
    SI_FSM_FAULT = 3'd3
  } si_fsm_e;

  function automatic logic [15:0] si_word_addr(input logic [31:0] byte_addr);
    si_word_addr = byte_addr[18:3];
  endfunction

  function automatic logic si_is_base_word(input logic [15:0] word);
    si_is_base_word = (word >= SI_WORD_BASE_START) &&
                      (word < (SI_WORD_BASE_START + SI_MASTER_NUM));
  endfunction

  function automatic logic si_is_offset_word(input logic [15:0] word);
    si_is_offset_word = (word >= SI_WORD_OFFSET_START) &&
                        (word < (SI_WORD_OFFSET_START +
                                 SI_MASTER_NUM * SI_OFFSET_NUM));
  endfunction

  function automatic logic si_is_mask_word(input logic [15:0] word);
    si_is_mask_word = (word >= SI_WORD_MASK_START) &&
                      (word < (SI_WORD_MASK_START +
                               SI_MASTER_NUM * SI_OFFSET_NUM));
  endfunction
endpackage
