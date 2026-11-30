# G07 ALU -- OpenROAD-flow-scripts design config (SKY130HD), used for the u50..u85 sweep
# Location in ORFS: flow/designs/sky130hd/g07_alu/config.mk
# Run: gmake DESIGN_CONFIG=./designs/sky130hd/g07_alu/config.mk FLOW_VARIANT=u75 CORE_UTILIZATION=75
export DESIGN_NICKNAME = g07_alu
export DESIGN_NAME = alu
export PLATFORM = sky130hd
export VERILOG_FILES = $(DESIGN_HOME)/src/g07_alu/alu.v $(DESIGN_HOME)/src/g07_alu/shifter.v
export VERILOG_INCLUDE_DIRS = $(DESIGN_HOME)/src/g07_alu
export SDC_FILE = $(DESIGN_HOME)/sky130hd/g07_alu/constraint.sdc
export CORE_UTILIZATION ?= 60
export CORE_ASPECT_RATIO = 1
export CORE_MARGIN = 5
export PLACE_DENSITY_LB_ADDON ?= 0.20
