# AXI4-Lite Protocol Controller (`AXI_PC`) — Verilog RTL

![Language](https://img.shields.io/badge/HDL-Verilog--2005-blue)
![Protocol](https://img.shields.io/badge/Protocol-AXI4--Lite%2032--bit-informational)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

A standalone **32-bit AXI4-Lite Protocol Controller (`axi4_lite_master`, `axi4_lite_slave`, `axi4_lite_top`)** bridging memory-mapped AXI4-Lite read/write transactions (`AW`, `W`, `B`, `AR`, `R` channels) to a peripheral register interface (`i2c_master`).

---

## Architecture

```mermaid
flowchart LR
    USR["User Trigger
start / write / addr / wr_data"] --> M["axi4_lite_master"]
    M -->|"AW / W / AR"| S["axi4_lite_slave
0x00..0x10 Registers"]
    S -->|"B / R / rd_data"| M
    S <--> P["i2c_master Peripheral
sda / scl"]
```

## Key Modules
- [`design/axi4_lite_master.v`](design/axi4_lite_master.v): FSM (`IDLE`, `WR_ADDR`, `WR_DATA`, `WR_RESP`, `RD_ADDR`, `RD_DATA`, `DONE`)
- [`design/axi4_lite_slave.v`](design/axi4_lite_slave.v): Register-mapped slave (`CONTROL=0x00`, `STATUS=0x04`, `TXDATA=0x08`, `RXDATA=0x0C`, `ADDR=0x10`)
- [`design/axi4_lite_top.v`](design/axi4_lite_top.v): Top-level AXI4-Lite wrapper (`ADDR_WIDTH=32`, `DATA_WIDTH=32`, `SYS_CLK_FREQ=50 MHz`)
- [`design/i2c_master.v`](design/i2c_master.v): Included I2C master dependency for self-contained compilation
- [`tb/tb_axi4_lite_top.v`](tb/tb_axi4_lite_top.v): AXI4-Lite testbench *(compiles cleanly; transaction completion timeout under debug)*

## Compile Command
```bash
iverilog -g2005 -o sim.vvp design/i2c_master.v design/axi4_lite_master.v design/axi4_lite_slave.v design/axi4_lite_top.v tb/tb_axi4_lite_top.v
```
