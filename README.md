# RISC-V 32-bit Pipelined Processor — RTL-to-GDSII (`sky130hd`)

This project implements a 5-stage pipelined 32-bit RISC-V (`riscv_top`) processor in Verilog-2005 and takes it through a complete **RTL-to-GDSII** ASIC physical design flow using **OpenROAD-flow-scripts (ORFS)** targeting the **SkyWater 130nm High-Density (`sky130hd`)** Process Design Kit (PDK).

---

## Table of Contents

- [Technologies & Tools Used](#technologies--tools-used)
- [Project Structure](#project-structure)
- [Processor Architecture](#processor-architecture)
- [How to Start / Run the Project](#how-to-start--run-the-project)
  - [1. Prerequisites](#1-prerequisites)
  - [2. Run the RTL-to-GDSII Flow (ORFS)](#2-run-the-rtl-to-gdsii-flow-orfs)
  - [3. Inspect Existing Layout & Databases](#3-inspect-existing-layout--databases)
  - [4. RTL Simulation Notes](#4-rtl-simulation-notes)
- [Physical Design Configuration & Results](#physical-design-configuration--results)
- [Final Layout Output (GDSII)](#final-layout-output-gdsii)
- [Known Notes & Tuning Tips](#known-notes--tuning-tips)

---

## Technologies & Tools Used

| Category | Technology / Tool | Details |
| :--- | :--- | :--- |
| **HDL** | Verilog-2005 | 15 RTL modules in `designs/src/riscv32/` |
| **Target PDK** | SkyWater 130nm (`sky130hd`) | `sky130_fd_sc_hd__tt_025C_1v80` corner |
| **ASIC Flow Framework** | OpenROAD-flow-scripts (ORFS) | Automated Make-based RTL-to-GDSII flow |
| **Logic Synthesis** | Yosys (`0.71+218`) + ABC | RTL elaboration and standard-cell mapping |
| **Physical Design & STA** | OpenROAD (`26Q2-1164-g08f67ee5ec`) | Floorplan, PDN, placement, CTS, routing, fill, timing |
| **Constraints** | SDC (`constraint.sdc`) | 10 ns clock period (100 MHz), 0.2 ns uncertainty |
| **Output Artifacts** | GDSII, DEF, ODB, Verilog netlist | Generated in `results/sky130hd/riscv_top/base/` |

---

## Project Structure

```text
e:\pr2\
├── designs/
│   ├── sky130hd/riscv32/
│   │   ├── config.mk                  # ORFS design & flow configuration
│   │   └── constraint.sdc             # Timing constraints (100 MHz clock)
│   └── src/riscv32/
│       ├── riscv_top.v                # Top-level 5-stage pipeline integration
│       ├── program_counter.v          # Program counter register
│       ├── instruction_memory.v       # 256 x 32-bit instruction memory
│       ├── if_id.v                    # IF/ID pipeline register (with flush/enable)
│       ├── register_file.v            # 32 x 32-bit register file + debug read ports
│       ├── control_unit.v             # Main opcode decoder
│       ├── imm_gen.v                  # I/S/B/U/J immediate generator
│       ├── alu_control.v              # ALU operation decoder
│       ├── hazard_detection.v         # Load-use hazard stall & bubble unit
│       ├── id_ex.v                    # ID/EX pipeline register
│       ├── forwarding_unit.v          # EX/MEM & MEM/WB data forwarding unit
│       ├── alu.v                      # 32-bit ALU (add/sub/logic/shifts/slt)
│       ├── ex_mem.v                   # EX/MEM pipeline register
│       ├── data_memory.v              # 256 x 32-bit data memory
│       └── mem_wb.v                   # MEM/WB pipeline register
├── images/
│   └── riscv_top_layout.jpg           # KLayout view of final 6_final.gds layout
├── logs/sky130hd/riscv_top/base/      # Per-stage logs & JSON metrics
├── reports/sky130hd/riscv_top/base/   # Synthesis, timing, congestion & DRC reports
└── results/sky130hd/riscv_top/base/   # ODB checkpoints, DEF, netlist, and final GDSII
```

---

## Processor Architecture

`riscv_top` implements a **5-stage pipelined RV32I-subset processor**:

1. **IF (Instruction Fetch)**: `program_counter` + `instruction_memory` (256 × 32-bit words).
2. **ID (Instruction Decode)**: `register_file` (with write-before-read bypass and 3 debug outputs `debug_reg1..3`), `control_unit`, `imm_gen`, `alu_control`, and `hazard_detection`.
3. **EX (Execute)**: `forwarding_unit` (EX-to-EX and MEM-to-EX forwarding), `alu`, and branch/jump target resolution.
4. **MEM (Memory Access)**: `data_memory` (256 × 32-bit words with synchronous writes and asynchronous reads).
5. **WB (Write Back)**: Selects between `PC + 4` (for `JAL`/`JALR`), loaded memory data, or ALU result.

### Supported Instructions

- **R-type (`0110011`)**: `ADD`, `SUB`, `AND`, `OR`, `XOR`, `SLL`, `SRL`, `SRA`, `SLT`, `SLTU`
- **I-type Arithmetic (`0010011`)**: `ADDI`, `ANDI`, `ORI`, `XORI`, `SLLI`, `SRLI`, `SRAI`, `SLTI`, `SLTIU`
- **Memory (`0000011`, `0100011`)**: Load & Store (`mem_read`, `mem_write`, word-indexed `address[9:2]`)
- **Branches (`1100011`)**: `BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`
- **Jumps**: `JAL` (`1101111`), `JALR` (`1100111`)
- **Upper Immediates**: `LUI` (`0110111`), `AUIPC` (`0010111`)

### Top-Level Ports (`riscv_top`)

- **Inputs**: `clk`, `reset`
- **Outputs**: `debug_pc[31:0]`, `debug_reg1[31:0]`, `debug_reg2[31:0]`, `debug_reg3[31:0]` (registers `x1`, `x2`, `x3`)

---

## How to Start / Run the Project

### 1. Prerequisites

This directory contains the design sources and pre-generated ORFS artifacts (`logs/`, `reports/`, `results/`). To re-run synthesis and place-and-route, you need **OpenROAD-flow-scripts (ORFS)** on **Linux**, **WSL2** (recommended on Windows), or **Docker**:

- **OpenROAD-flow-scripts**: <https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts>
  - Ensure `yosys`, `openroad`, and `klayout` (included in standard ORFS builds/Docker images) are available in your `PATH` or ORFS environment (`source env.sh`).
- **Optional**:
  - **KLayout** (cross-platform) to view `6_final.gds`.
  - **Icarus Verilog (`iverilog`)** / **Verilator** + **GTKWave** for RTL testbench simulation.

### 2. Run the RTL-to-GDSII Flow (ORFS)

Inside your Linux/WSL2 terminal with ORFS installed (for example, `~/OpenROAD-flow-scripts/flow`):

1. **Copy the `designs/` folder** from this project into your ORFS `flow/designs/` directory (or mount it if using Docker):

   ```bash
   # Example from WSL2 when this project is at /mnt/e/pr2
   cp -r /mnt/e/pr2/designs/* ~/OpenROAD-flow-scripts/flow/designs/
   ```

2. **Run the full flow** from `<ORFS_ROOT>/flow`:

   ```bash
   cd ~/OpenROAD-flow-scripts
   source env.sh
   cd flow

   make DESIGN_CONFIG=./designs/sky130hd/riscv32/config.mk
   ```

3. **Run individual flow stages** (optional):

   ```bash
   make DESIGN_CONFIG=./designs/sky130hd/riscv32/config.mk synth      # Yosys synthesis
   make DESIGN_CONFIG=./designs/sky130hd/riscv32/config.mk floorplan  # Floorplan + tapcell + PDN
   make DESIGN_CONFIG=./designs/sky130hd/riscv32/config.mk place      # Global & detailed placement
   make DESIGN_CONFIG=./designs/sky130hd/riscv32/config.mk cts        # Clock tree synthesis
   make DESIGN_CONFIG=./designs/sky130hd/riscv32/config.mk route      # Global & detailed routing
   make DESIGN_CONFIG=./designs/sky130hd/riscv32/config.mk finish     # GDS merge & final reports
   ```

4. **Clean build outputs** before a fresh run:

   ```bash
   make DESIGN_CONFIG=./designs/sky130hd/riscv32/config.mk clean_all
   ```

### 3. Inspect Existing Layout & Databases

You can inspect the pre-generated physical design outputs right away without re-running the flow:

- **OpenROAD GUI** (load the routed/final `.odb` database from `<ORFS_ROOT>/flow`):

  ```bash
  make DESIGN_CONFIG=./designs/sky130hd/riscv32/config.mk gui_final
  ```

  Or directly in `openroad -gui`:

  ```tcl
  read_db results/sky130hd/riscv_top/base/6_final.odb
  ```

- **KLayout** (view the final GDSII layout):
  Open `results/sky130hd/riscv_top/base/6_final.gds` (or `6_1_merged.gds`) in KLayout.

### 4. RTL Simulation Notes

- `designs/src/riscv32/instruction_memory.v` initializes instructions with:
  ```verilog
  $readmemh("programs/program.hex", memory);
  ```
- Before simulating `riscv_top`, create a `programs/program.hex` file relative to your simulation working directory and compile all `designs/src/riscv32/*.v` files with a testbench using `iverilog` or `verilator`.

---

## Physical Design Configuration & Results

### Key `config.mk` & `constraint.sdc` Settings

- **Clock**: `10.000 ns` period (`100 MHz`), `0.200 ns` clock uncertainty
- **`CORE_UTILIZATION`**: `40`
- **`TNS_END_PERCENT`**: `100`
- **`SETUP_REPAIR_PHASES`**: `LEGACY`
- **`SWAP_ARITH_OPERATORS`**: `0`
- **`OPENROAD_HIERARCHICAL`**: `0`
- **`DETAILED_ROUTE_END_ITERATION`**: `5`
- **`SKIP_ANTENNA_REPAIR`**: `1`
- **`SKIP_ANTENNA_REPAIR_POST_DRT`**: `1`

### Summary of Existing Run Metrics (`sky130hd/riscv_top/base`)

| Stage | Key Metrics Observed |
| :--- | :--- |
| **Synthesis (`1_synth`)** | 27,696 cells, `371,334.89 µm²` cell area (57.56% sequential: 8,540 `dfrtp_1` + 1 `dfstp_1`) |
| **Floorplan (`2_1_floorplan`)** | Die `965.5 × 965.5 µm` (`932,190 µm²`), Core `924,423 µm²`, ~40.17% initial utilization, 353 rows (`unithd`) |
| **CTS (`4_1_cts`)** | 41,942 cells, 47.16% utilization, Setup WNS `2.44 ns` (`Fmax ≈ 132.2 MHz`), Hold WNS `0.16 ns`, TNS `0` |
| **Global Route (`5_1_grt`)** | 41,956 cells (`436,253 µm²`, 47.19% utilization), Setup WNS `1.87 ns` (`Fmax ≈ 122.9 MHz`), Hold WNS `0.18 ns`, Total Power `~79.6 mW` |
| **Detailed Route (`5_2_route`)** | Wirelength `3,509,269 µm`, `390,515` vias, 5 iterations, `2,561` DRC violations, `874` antenna net violations |
| **GDS Merge (`6_1_merge`)** | Completed with `No orphan cells in the final layout`; outputs `6_final.gds`, `6_final.def`, `6_final.odb`, `6_final.v` |

---

## Final Layout Output (GDSII)

Below is the final routed GDSII layout (`results/sky130hd/riscv_top/base/6_final.gds`) for `riscv_top` on `sky130hd` viewed in **KLayout**:

![riscv_top Final GDSII Layout](images/riscv_top_layout.jpg)

---

## Known Notes & Tuning Tips

- **Register-Based Memories**: Both `register_file.v` (`32 × 32`) and `data_memory.v` (`256 × 32`) are synthesized into flip-flops (`sky130_fd_sc_hd__dfrtp_1`) rather than SRAM macros, which accounts for most of the cell count and area.
- **Remaining DRC & Antenna Violations**: `config.mk` caps detailed routing at 5 iterations (`DETAILED_ROUTE_END_ITERATION = 5`) and disables antenna repair (`SKIP_ANTENNA_REPAIR = 1`, `SKIP_ANTENNA_REPAIR_POST_DRT = 1`) for faster turnaround. Remove or relax these overrides (e.g., set `DETAILED_ROUTE_END_ITERATION = 64` and `SKIP_ANTENNA_REPAIR = 0`) if you want a DRC-clean / antenna-clean signoff run.
- **Final `6_report` Step**: In the existing logs (`logs/sky130hd/riscv_top/base/6_report.log`), OpenROAD's `estimate_parasitics` failed with `EST-0003` (`OpenRCX is not enabled for this platform or detailed route was skipped`), even though `6_final.odb`, `6_final.def`, `6_final.gds`, and `6_final.v` were already produced.
