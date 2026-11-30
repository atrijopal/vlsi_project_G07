# G07 ALU -- timing intent for the SKY130HD flow (ORFS: flow/designs/sky130hd/g07_alu/constraint.sdc)
# The ALU is combinational: a virtual 20 ns clock (50 MHz) sets the input-to-output budget.
# SKY130HD Liberty units: ns and pF.
create_clock -name virtual_clk -period 20.000
set_input_delay  -clock virtual_clk 0.000 [all_inputs]
set_output_delay -clock virtual_clk 0.000 [all_outputs]
set_input_transition 0.100 [all_inputs]
set_load 0.005 [all_outputs]
