# G07 -- T07 ALU and barrel shifter

Members: Rahul Jain (250102080), Archit Murali Rohida (250102018), Manavdeep Singh (250102057), Isam Ahammed (250102043), Atrijo Pal (250102019)
Module owner for integration questions: Rahul Jain

Full report: `G07_Final_Report.pdf` · Source listings: `G07_Code_Listings.pdf` (both in `doc/`)

## 1. Files

| File | What it is |
|---|---|
| `include/rv16_defs.vh` | Shared coordinator header, not edited; supplies the `` `ALU_xxx `` codes |
| `rtl/alu.v` | 16-bit ALU: ten operations, one shared adder/subtractor, four flags; instantiates `shifter` |
| `rtl/shifter.v` | Structural logarithmic barrel shifter: bit reversal + four 2:1 mux stages; no `<<` `>>` `>>>` |
| `tb/tb_alu.v` | Self-checking ALU testbench: T07-TD, T07-1, T07-2, T07-3, T07-6; dumps `tb_alu.vcd` |
| `tb/tb_shifter.v` | Self-checking shifter testbench: T07-4, T07-5; dumps `tb_shifter.vcd` |
| `Makefile` | `make test` (both testbenches, fails unless each prints `PASS`), `make lint`, `make clean` |
| `formal/` | `alu_spec.v`, `shifter_spec.v`, `prove.ys`: SAT equivalence proof against reference models |
| `synthesis/constraint.xdc` | Vivado constraint: 20 ns virtual clock, 2 ns input and output delays |
| `openroad/` | `config.mk` and `constraint.sdc` for the SKY130HD flow, and `6_final.gds` (final GDSII of the 80 % run) (Section 6.5) |
| `doc/` | `G07_README.md` (the same README, as the handbook layout requires), `G07_Final_Report.pdf`, `G07_Code_Listings.pdf`, `G07_wave.png`, `G07_block_diagram.png`, evidence screenshots in `img/`, run logs in `logs/` |

## 2. Ports

All ports are implemented; names, widths and directions are identical to the task sheet.

| Port | Dir | Width | Description |
|---|---|---|---|
| ***alu*** | | | |
| `a` | in | 16 | operand A |
| `b` | in | 16 | operand B |
| `op` | in | 4 | `` `ALU_xxx `` |
| `y` | out | 16 | result |
| `zero` | out | 1 | y == 0 |
| `neg` | out | 1 | y[15] |
| `carry` | out | 1 | adder carry out (ADD/SUB only) |
| `ovf` | out | 1 | signed overflow (ADD/SUB only) |
| ***shifter*** | | | |
| `x` | in | 16 | value |
| `shamt` | in | 4 | shift amount |
| `right` | in | 1 | 1 = right, 0 = left |
| `arith` | in | 1 | 1 = arithmetic (only with right=1) |
| `y` | out | 16 | result |

## 3. Design

![ALU block diagram](doc/G07_block_diagram.png)

**Operations.** `op` selects ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND (codes 0–9 from `rv16_defs.vh`). Codes 10–15 hit the `default` branch and give `y = 0`.

**One adder for four operations.** `sub = (op == ALU_SUB) | (op == ALU_SLT) | (op == ALU_SLTU)` and
`sum[16:0] = {1'b0, a} + {1'b0, b ^ {16{sub}}} + {16'd0, sub}`. With `sub = 1` this is `a + ~b + 1 = a - b`, so SUB, SLT and SLTU reuse the ADD hardware. ADD and SUB return `y = sum[15:0]`.

**Flags.** `carry = sum[16]` for ADD and SUB (for SUB, 1 = no borrow, i.e. a ≥ b unsigned). Signed overflow is `~(a[15]^b[15]) & (a[15]^sum[15])` for ADD and `(a[15]^b[15]) & (a[15]^sum[15])` for SUB. `carry` and `ovf` are 0 for every other operation; `zero = (y == 0)` and `neg = y[15]` always describe `y`.

**Comparisons.** `SLT = sum[15] ^ ovf_sub` (sign of a − b, corrected on overflow) and `SLTU = ~sum[16]` (the borrow). Example: 8000 vs 7FFF gives SLT = 1 (−32768 < 32767) and SLTU = 0 (32768 > 32767).

**Shifter.** The ALU drives `x = a`, `shamt = b[3:0]`, `right = (op != ALU_SLL)`, `arith = (op == ALU_SRA)`. For a left shift the input is bit-reversed, shifted right and reversed back, so a single right-shift network serves SLL, SRL and SRA. Four 16-bit 2:1 mux stages shift by 1, 2, 4 and 8 under `shamt[0..3]`. Vacated bits receive `fill = right & arith & x[15]`; gating with `right` makes the undefined case `right = 0, arith = 1` a plain logical left shift (the skeleton had `arith & x[15]`).

**No latches.** The `always @*` block assigns defaults to `y`, `carry`, `ovf` first and the `case` has a `default`; Vivado reports 0 latches.

Vivado elaborated (RTL) schematics:

![ALU RTL schematic](doc/img/alu_rtl_schematic.jpeg)
*`alu`: operand XOR, the two RTL_ADD nodes of `{0,a} + {0,b'} + sub`, the `shifter` instance, logic operations and the result/carry/ovf multiplexers.*

![Shifter RTL schematic](doc/img/shifter_rtl_schematic.jpeg)
*`shifter`: input reversal mux, four shift stages s0–s3 and the per-bit output reversal muxes.*

## 4. Verification

```
make test -> PASS
```

Run on 28 Nov 2026 with Icarus Verilog 12.0 (`-g2005 -I include`), Verilator 5.032, Yosys 0.52. Full output in `logs/`.

| Test ID | What it checks | Checks | Result |
|---|---|---:|---|
| T07-TD | The six vectors of the task-sheet timing diagram (ADD, SUB, SLT, SLTU, SRA, AND), all outputs | 6 | PASS |
| T07-1 | All ten operations: corner set {0, 1, 7FFF, 8000, 8001, FFFF}² per op, then 1 000 000 random vectors, against a reference model using Verilog operators; y and all four flags compared, X detected | 1 000 360 | PASS |
| T07-2 | ADD/SUB flags: both signed-overflow directions, carry/borrow at the unsigned boundary, zero result | 9 | PASS |
| T07-3 | SLT/SLTU for 8000 vs 7FFF, FFFF vs 0000, equal operands | 6 | PASS |
| T07-4 | Shifter: every shamt, all three modes, 4096 random values plus 0000, FFFF, AAAA, 5555 and all 16 single-bit patterns | 197 568 | PASS |
| T07-5 | SRA of 8000, 8001, FFFF by 15 gives FFFF; SRL of 8000 by 15 gives 0001 | 4 | PASS |
| T07-6 | Op codes 10–15 give y = 0 and no X | 18 | PASS |
| Lint | `make lint`: `verilator --lint-only -Wall` on alu+shifter and on shifter alone | — | no warnings |
| Formal (extra) | `yosys -s formal/prove.ys`: alu equals an independent reference model for all 2³⁶ inputs, shifter for all 2²² | all inputs | SUCCESS |

Both testbenches are self-checking, label every test with its ID in a `$display`, end with exactly one `PASS` / `FAIL: <n> errors` line and `$finish`, and dump a VCD.

The checks were confirmed to be able to fail: with ADD overflow forced to 0 in a copy of `alu.v`, `make test` printed `FAIL: 24828 errors` and exited with an error, and the formal proof reported `proof did fail`.

**Waveform** (`G07_wave.png`), matching the task-sheet timing diagram:

![Timing-diagram waveform](doc/G07_wave.png)

It shows the first 6 ns of `tb_alu.vcd` (T07-TD), one vector per ns. Values read from the VCD:

| t (ns) | op | a | b | y | carry | ovf | zero | neg |
|---|---|---|---|---|---|---|---|---|
| 0 | ADD | 7FFF | 0001 | 8000 | 0 | 1 | 0 | 1 |
| 1 | SUB | 0000 | 0001 | FFFF | 0 | 0 | 0 | 1 |
| 2 | SLT | FFFF | 0001 | 0001 | 0 | 0 | 0 | 0 |
| 3 | SLTU | FFFF | 0001 | 0000 | 0 | 0 | 1 | 0 |
| 4 | SRA | 8000 | 0004 | F800 | 0 | 0 | 0 | 1 |
| 5 | AND | F0F0 | 0FF0 | 00F0 | 0 | 0 | 0 | 0 |

This matches the timing diagram of the task sheet exactly.

Testbench run (Icarus Verilog), every test ID passing:

![Testbench terminal output](doc/img/tb_run_terminal.jpeg)

More waveforms:

![ALU corner sweep, ops 0-5](doc/img/wave_alu_corners_ops0-5.jpeg)
*`tb_alu` T07-1: corner-set sweep for operations 0–5.*

![ALU ADD corner sweep](doc/img/wave_alu_add_corners.jpeg)
*`tb_alu` T07-1 zoomed on ADD: 7FFF + 0001 = 8000 raises `ovf`.*

![Shifter all shift amounts](doc/img/wave_shifter_all_shamt.jpeg)
*`tb_shifter` T07-4: x = 71A7, every `shamt`, all three modes.*

![Shifter T07-5](doc/img/wave_shifter_t07-5.jpeg)
*`tb_shifter` T07-5: shamt = F; SRA of 8000/8001/FFFF gives FFFF, SRL of 8000 gives 0001.*

## 5. Synthesis (Digilent Basys 3: Artix-7 XC7A35T, xc7a35tcpg236-1; Vivado 2025.2; 50 MHz)

| LUT | FF | LUTRAM | BRAM | DSP | worst path (ns) | path description |
|---:|---:|---:|---:|---:|---:|---|
| 166 | 0 | 0 | 0 | 0 | 10.434 | `op[1]` → `zero`: IBUF → LUTs → 2 × CARRY4 → LUT3, LUT5, 3 × LUT6 → OBUF; 9 logic levels, 5.279 ns logic + 5.155 ns estimated routing |

- 10.434 ns is the **post-synthesis estimate**, not a post-route delay. The run used `alu` as the top level, so the path includes the input and output buffers.
- Constraint (`synthesis/constraint.xdc`): 20 ns virtual clock (50 MHz), 2 ns input and 2 ns output delay. Slack = 20 − 2 − 2 − 0.025 − 10.434 = **+5.541 ns** (WNS +5.541 ns, WHS +5.949 ns, 0 of 20 endpoints failing).
- Other resources: 6 F7 muxes, 0 F8, 0 latches, 5 CARRY4.

![ALU utilization](doc/img/alu_utilization.jpeg)
*ALU utilization: 166 LUTs, 0 registers, 0 latches, 6 F7 muxes.*

![ALU DSP usage](doc/img/alu_utilization_dsp.jpeg)
*ALU: 0 DSPs.*

![ALU worst path](doc/img/alu_timing_worst_path.jpeg)
*Worst path `op[1]` → `zero` from `alu_timing.rpt` (design state: Synthesized).*

![ALU timing summary](doc/img/alu_timing_summary.jpeg)
*Timing summary: all user-specified constraints met.*

## 6. Task-specific items

### 6.1 One shared 16-bit adder/subtractor
The ALU contains exactly one 16-bit adder/subtractor, `sum = {0,a} + {0, b ^ {16{sub}}} + sub`, shared by ADD, SUB, SLT and SLTU (Section 3); there is no separate subtractor or comparator.

**CARRY4 evidence.** `get_cells -hier -filter {REF_NAME == CARRY4}` returns five cells: `y_OBUF[3]_inst_i_6`, `y_OBUF[7]_inst_i_7`, `y_OBUF[11]_inst_i_7`, `ovf_OBUF_inst_i_2`, `carry_OBUF_inst_i_2` (below). The adder is 17 bits wide; one CARRY4 handles 4 bits, so four cells cover `sum[15:0]` (bits 3:0, 7:4, 11:8, 15:12) and the fifth produces `sum[16]`. A second 16-bit adder or comparator would need at least four more CARRY4, so five cells are consistent with one shared 17-bit chain. The `+ sub` term is absorbed into the chain's carry input.

![CARRY4 cells](doc/img/alu_carry4_cells.jpeg)
*Vivado Tcl query: five CARRY4 cells in `alu`.*

### 6.2 Shifter LUT count
Structural `shifter` synthesised alone: **49 LUTs**, 0 F7/F8, 0 FF, 0 BRAM, 0 DSP.

### 6.3 Worst ALU path
10.434 ns, `op[1]` → `zero` (Section 5): from the op code, through the shared adder, to the zero detector that waits for the selected 16-bit result.

### 6.4 Comparison with a `<<` `>>` `>>>` version
The same shifter written with the shift operators was synthesised for the same part with the same tool.

| Resource | Structural `shifter.v` | Operator version |
|---|---:|---:|
| Slice LUTs | 49 | 68 |
| Slice Registers | 0 | 0 |
| BRAM | 0 | 0 |
| DSP | 0 | 0 |
| F7 muxes | 0 | 2 |

The structural version uses 19 fewer LUTs, (68 − 49) / 68 = **27.9 % less**, and no F7 muxes. The operator code describes three separate shifts followed by a selection; the structural code shares one right-shift network across all three modes. ![Structural shifter utilization](doc/img/shifter_structural_utilization.jpeg)
*Structural `shifter.v`: 49 LUTs, 0 F7 muxes.*

![Structural shifter BRAM/DSP](doc/img/shifter_structural_bram_dsp.jpeg)
*Structural `shifter.v`: 0 BRAM, 0 DSP.*

![Behavioural shifter utilization](doc/img/shifter_behavioural_utilization.jpeg)
*Operator (`<<` `>>` `>>>`) version: 68 LUTs, 2 F7 muxes.*

### 6.5 Additional work: ASIC implementation (OpenROAD, SKY130HD)
`alu` (with `shifter`) was taken from RTL to a DRC-clean GDSII with OpenROAD-flow-scripts on `sky130hd` (typical corner, 25 °C, 1.8 V), 20 ns virtual clock with 0 ns I/O delays (`openroad/constraint.sdc`). Target utilisation was swept over eleven values (50–85 %), changing nothing else. Figures are from the team's ORFS reports and logs (full analysis: `G07_Final_Report.pdf`, Section 8). The five fully characterised runs:

| Target U | Die (µm²) | Critical delay (ns) | Slack (ns) | Power (µW) | Wire (µm) | DRC |
|---:|---:|---:|---:|---:|---:|---|
| 50 % | 7870.35 | 4.78 | 15.22 | 82.1 | 11 627 | 0 |
| 60 % | 6700.24 | 5.25 | 14.75 | 81.3 | 11 190 | 0 |
| 65 % | 6246.53 | 5.17 | 14.83 | 80.9 | 10 994 | 0 |
| 70 % | 5856.08 | 4.70 | 15.30 | 81.0 | 10 580 | 0 |
| 75 % | 5516.03 | 5.20 | 14.80 | 80.2 | 10 120 | 0 |

Beyond 75 %:

| Target U | Outcome |
|---|---|
| 80 % | GDSII with 0 DRC violations (`openroad/6_final.gds`). Area measured from the GDSII: die 72.23 × 72.23 µm = 5217.17 µm², core 3716.06 µm², design area 3309 µm², 89 % final utilisation. Timing and power not extracted |
| 81 %, 82 % | Detailed routing complete (die 5161.70 / 5107.25 µm², 0 routing DRC); final reporting stopped on a GUI error (GUI-0077), so no final GDSII |
| 83–85 % | Global placement failed (FLW-0024): the computed placement density target exceeded 1.0 with `PLACE_DENSITY_LB_ADDON = 0.20` |

Among the fully characterised runs, 75 % gives the smallest die, shortest wiring and lowest power, and 70 % the shortest delay; 80 % is the most compact DRC-clean layout (die 5.42 % smaller than 75 %). The 82–83 % boundary is specific to these placement settings, not a technology limit. The ASIC and FPGA timing numbers use different I/O budgets and corners, so they are not directly comparable. LVS was not run (see the sign-off table below).

![Utilisation sweep](doc/img/openroad_utilisation_sweep.png)
*Die area, wirelength and power against target utilisation; 75 % highlighted.*

![OpenROAD final layout](doc/img/openroad_gui_final_layout.png)
*Final routed layout in the OpenROAD GUI.*

![KLayout GDS](doc/img/klayout_6_final_gds.png)
*Merged GDSII (`openroad/6_final.gds`, 80 % run, 72.23 µm square die) in KLayout, sky130 layers.*

**Layout sign-off.** DRC was run with **KLayout** (sky130hd rule deck) on each final GDSII.

| Check | Result |
|---|---|
| KLayout DRC | **0 violations**, in every run that produced a GDSII (50, 60, 65, 70, 75, 80 %) |
| Setup / hold | **0 violations** (TNS = 0, worst setup slack +14.75 ns and hold slack +0.60 ns at 60 %); extracted for the 50–75 % runs, not for 80 % |
| Antenna | **0 violations** in every run that was routed |
| LVS | **Not run**: the flow was not taken through Netgen, so there is no LVS result to report |
| Final area and utilisation | 60 % baseline: die 6700.24 µm², design area 3329 µm², 66 % final utilisation. 80 % GDSII: die 5217.17 µm², design area 3309 µm², 89 % final utilisation |
| GDS screenshot | KLayout view of `openroad/6_final.gds` below |

Flow stages:

| | |
|---|---|
| ![Floorplan](doc/img/openroad_01_floorplan.png) Floorplan | ![Tap cells](doc/img/openroad_02_tapcells.png) Tap cells |
| ![Power distribution](doc/img/openroad_03_power_distribution.png) Power distribution | ![Global placement](doc/img/openroad_04_global_placement.png) Global placement |
| ![Detailed placement](doc/img/openroad_06_detailed_placement.png) Detailed placement | ![Global routing](doc/img/openroad_07_global_routing.png) Global routing |
| ![Detailed routing](doc/img/openroad_09_detailed_routing.png) Detailed routing | ![Final layout](doc/img/openroad_10_final_layout.png) Final layout |

## 7. Known issues

- No functional issues: all required tests pass, lint is clean and the formal check proves equivalence for every input.
- The core does not use the flags (task sheet); they are produced and checked in T07-2.
- `right = 0, arith = 1` is undefined in the task sheet; this shifter treats it as a logical left shift.
- Target board: the handbook cover names the ZCU104, but the README template, the CARRY4 requirement and G24's `basys3.xdc` point to Basys 3, so synthesis targets xc7a35tcpg236-1.
- The Vivado runs used `alu` / `shifter` as top level, not out-of-context, so the reported path includes IBUF/OBUF delay.
