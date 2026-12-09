# Run from sim/ or use make -C sim <target>.
VCS ?= vcs
URG ?= urg
VCS_FLAGS := -full64 -sverilog -ntb_opts uvm-1.2 -timescale=1ns/1ps -f files.f -top tb_top
METRICS := line+cond+branch+tgl+fsm+assert
COV_HIER := uart_rtl_cov.hier
RANDOM_DB := uart_random.vdb

TEST ?= uart_smoke_test
SEED ?= 1

.PHONY: elab run elab_sva run_sva report_sva elab_random report_base select_tests report_random report_uncovered

elab:
	$(VCS) $(VCS_FLAGS) -o simv -l compile.log

run:
	./simv +UVM_TESTNAME=$(TEST) +ntb_random_seed=$(SEED) -l $(TEST)_s$(SEED).log

elab_sva:
	$(VCS) $(VCS_FLAGS) -o simv_sva -l compile_sva.log \
	    -cm $(METRICS) -cm_hier $(COV_HIER) -cm_dir tx_sva.vdb

run_sva:
	./simv_sva +UVM_TESTNAME=uart_tx_fifo_test +ntb_random_seed=1 \
	    -cm $(METRICS) -cm_dir tx_sva.vdb -cm_name tx_fifo_sva_s1 -l tx_fifo_sva_s1.log

report_sva:
	$(URG) -dir tx_sva.vdb -metric assert -format both -show ratios -report tx_sva_report

elab_random:
	$(VCS) $(VCS_FLAGS) -o simv_random -l compile_random.log \
	    -cm $(METRICS) -cm_hier $(COV_HIER) -cm_dir $(RANDOM_DB)

# Build the baseline before starting the random runs in the same database.
report_base:
	$(URG) -dir $(RANDOM_DB) -format both -show ratios -report cov_before_random

# Select the seven baseline runs and the ten intended random seeds.
select_tests:
	$(URG) -dir $(RANDOM_DB) -show availabletests | \
	    grep -E '^uart_random/uart_((smoke|rx_fifo|tx_fifo|rx_error)_test_s1|rx_mix_test_s[1-3]|random_test_s([1-9]|10))$$' > valid_tests.txt
	@test "$$(wc -l < valid_tests.txt)" -eq 17 || { \
	    echo "Expected seven baseline and ten random runs in $(RANDOM_DB)." >&2; exit 1; }

report_random: select_tests
	$(URG) -dir $(RANDOM_DB) -tests valid_tests.txt -format both -show ratios -report cov_after_random_10seeds

report_uncovered: select_tests
	$(URG) -dir $(RANDOM_DB) -tests valid_tests.txt -metric line+branch \
	    -show brief -format both -show ratios -report cov_uncovered
