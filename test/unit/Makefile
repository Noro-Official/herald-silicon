# The voted hold timers against an independent model in Python, in Verilator. Every clock is compared.
SIM ?= verilator
TOPLEVEL_LANG = verilog
VERILOG_SOURCES = $(PWD)/../../src/vote.v $(PWD)/../../src/hold_timer.v
EXTRA_ARGS += -DSIM -Wno-fatal --timing
TOPLEVEL = hold_vote
COCOTB_TEST_MODULES = test_hold
include $(shell cocotb-config --makefiles)/Makefile.sim
