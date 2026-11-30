# G07 -- T07 ALU and barrel shifter : unit-test Makefile (handbook Sections 5.2-5.3)
# Run from the repository root (the folder that holds include/, rtl/, tb/).
#   make test   -> builds and runs tb_alu and tb_shifter; fails if either does not print PASS
#   make lint   -> verilator --lint-only -Wall on both RTL files
#   make clean  -> removes build/ and the VCD files
# If you already have a Makefile (e.g. for OpenROAD), copy the targets below into it.

IVERILOG  ?= iverilog
VVP       ?= vvp
VERILATOR ?= verilator
INC       := include
BUILD     := build

.PHONY: test test_alu test_shifter lint clean

test: test_alu test_shifter
	@echo "make test: tb_alu PASS, tb_shifter PASS"

$(BUILD):
	mkdir -p $(BUILD)

# Handbook 5.2.4 form: iverilog -g2005 -I include -o sim tb_x.v x.v && vvp sim
test_alu: | $(BUILD)
	$(IVERILOG) -g2005 -I $(INC) -o $(BUILD)/sim_alu tb/tb_alu.v rtl/alu.v rtl/shifter.v
	$(VVP) -n $(BUILD)/sim_alu | tee $(BUILD)/tb_alu.log
	@grep -qx 'PASS' $(BUILD)/tb_alu.log && ! grep -q '^FAIL' $(BUILD)/tb_alu.log \
	  || { echo "*** tb_alu did not PASS"; exit 1; }

test_shifter: | $(BUILD)
	$(IVERILOG) -g2005 -I $(INC) -o $(BUILD)/sim_shifter tb/tb_shifter.v rtl/shifter.v
	$(VVP) -n $(BUILD)/sim_shifter | tee $(BUILD)/tb_shifter.log
	@grep -qx 'PASS' $(BUILD)/tb_shifter.log && ! grep -q '^FAIL' $(BUILD)/tb_shifter.log \
	  || { echo "*** tb_shifter did not PASS"; exit 1; }

lint:
	$(VERILATOR) --lint-only -Wall -I$(INC) --top-module alu rtl/alu.v rtl/shifter.v
	$(VERILATOR) --lint-only -Wall -I$(INC) --top-module shifter rtl/shifter.v
	@echo "make lint: no warnings"

clean:
	rm -rf $(BUILD) tb_alu.vcd tb_shifter.vcd
