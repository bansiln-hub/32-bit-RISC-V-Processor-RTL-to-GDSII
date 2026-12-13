# 32-bit RISC-V Processor — RTL to GDSII

## Project Overview
Design and physical implementation of a 32-bit RISC-V processor using Verilog HDL and the OpenROAD RTL-to-GDSII flow.

## Architecture
- 32-bit datapath
- 5-stage pipeline: IF, ID, EX, MEM, WB
- 32 general-purpose registers
- ALU with arithmetic and logical operations
- Instruction decoder and immediate generator
- Data memory and instruction memory
- Data forwarding unit
- Hazard detection and pipeline control
- Branch and jump support

## Tools Used
- Verilog HDL
- Icarus Verilog
- Yosys
- OpenROAD
- SKY130HD PDK
- KLayout
- Ubuntu 24.04 / WSL

## Physical Design
The design was taken through synthesis, floorplanning, placement, clock-tree synthesis, global routing, detailed routing, filler insertion, and GDSII generation.

Final layout:
`results/sky130hd/riscv_top/base/6_final.gds`

## Repository Contents
- `designs/src/riscv32/` — Verilog RTL source
- `designs/sky130hd/riscv32/` — OpenROAD configuration and constraints
- `results/` — Final GDSII, DEF and netlist
- `reports/` — Physical design reports
- `logs/` — OpenROAD flow logs

## Notes
This is an educational implementation. The generated layout has not been demonstrated to be signoff-clean; antenna violations were reported during routing.
