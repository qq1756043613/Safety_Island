VCS ?= vcs
VERDI ?= verdi

TOP          ?= top_tb
TEST         ?= si_smoke_test
UVM_VERBOSITY?= UVM_MEDIUM
EXTRA_ARGS   ?=
LOG_DIR      ?= log
SIMV         ?= simv

VCS_FLAGS = -full64 -sverilog +v2k -timescale=1ns/1ps \
            -debug_access+all -kdb -ntb_opts uvm-1.2 \
            -l $(LOG_DIR)/compile.log

RUN_FLAGS = +UVM_TESTNAME=$(TEST) +UVM_VERBOSITY=$(UVM_VERBOSITY) \
            $(EXTRA_ARGS) -l $(LOG_DIR)/$(TEST).log

.PHONY: compile run smoke config normal timeout error stress ooo interleaving parity stuckat transient regression coverage waves clean

$(LOG_DIR):
	mkdir -p $(LOG_DIR)

compile: $(LOG_DIR)
	$(VCS) $(VCS_FLAGS) -f rtl_filelist.f -f tb_filelist.f -top $(TOP) -o $(SIMV)

run: compile
	./$(SIMV) $(RUN_FLAGS)

smoke:
	$(MAKE) run TEST=si_smoke_test

config:
	$(MAKE) run TEST=si_config_test

normal:
	$(MAKE) run TEST=si_normal_op_test

timeout:
	$(MAKE) run TEST=si_timeout_test

error:
	$(MAKE) run TEST=si_error_resp_test

stress:
	$(MAKE) run TEST=si_stress_test

ooo:
	$(MAKE) run TEST=si_out_of_order_test

interleaving:
	$(MAKE) run TEST=si_interleaving_test

parity:
	$(MAKE) run TEST=si_parity_error_test

stuckat:
	$(MAKE) run TEST=si_stuckat_campaign EXTRA_ARGS="+SI_FAULT_MODE=stuckat_reg"

transient:
	$(MAKE) run TEST=si_transient_campaign EXTRA_ARGS="+SI_FAULT_MODE=transient_reg"

regression:
	$(MAKE) smoke
	$(MAKE) config
	$(MAKE) normal
	$(MAKE) timeout
	$(MAKE) error
	$(MAKE) stress
	$(MAKE) ooo
	$(MAKE) interleaving
	$(MAKE) parity
	$(MAKE) stuckat
	$(MAKE) transient

coverage:
	urg -dir simv.vdb -report coverage_report

waves:
	$(VERDI) -ssf safety_island.fsdb -top $(TOP) -script waves.tcl

clean:
	rm -rf csrc $(SIMV) $(SIMV).daidir *.fsdb *.vpd *.vdb DVEfiles ucli.key \
	       novas.* verdiLog coverage_report $(LOG_DIR)
