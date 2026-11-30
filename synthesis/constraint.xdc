# This ALU has no clock port; use a virtual clock for input/output timing.
# Illustrative timing budget, not a physical clock inside the ALU.
create_clock -name virtual_clk -period 20.0
set_input_delay 2.0 -clock virtual_clk [all_inputs]
set_output_delay 2.0 -clock virtual_clk [all_outputs]

