# Ibex on Windows — Setup & Run Guide

This document explains how to build and simulate the **Ibex RISC-V CPU** on Windows using Docker, since the required toolchain (Verilator, RISC-V GCC, Fusesoc v2.4.3) is Linux-only.

---

## Table of Contents

1. [Requirements](#requirements)
2. [Architecture Overview](#architecture-overview)
3. [Quick Start](#quick-start)
4. [Detailed Procedure](#detailed-procedure)
5. [Docker Build Environment](#docker-build-environment)
6. [Understanding the Output Files](#understanding-the-output-files)
7. [Available Configurations](#available-configurations)
8. [Troubleshooting](#troubleshooting)
9. [Reference Links](#reference-links)

---

## Requirements

| Item | Version | Status |
|------|---------|--------|
| Windows | 10/11 | ✅ |
| Git for Windows | 2.x | ✅ |
| Docker Desktop | 4.0+ | ✅ |
| WSL2 Backend | Enabled | ✅ |

### Verify prerequisites

```powershell
# Check Docker
docker --version
docker ps  # should show "CONTAINER ID" (daemon running)

# Check Git
git --version
```

---

## Architecture Overview

```mermaid
graph TD
    subgraph "Windows Host"
        A[ibex-master/] --> B[run_ibex.sh]
        A --> C[build/ artifacts]
        A --> D[ibex_simple_system.log]
    end
    
    subgraph "Docker Container (Ubuntu 22.04)"
        E[riscv32-unknown-elf-gcc]
        F[Verilator 4.210]
        G[Fusesoc 2.4.3]
        H[Python + packaging]
    end
    
    B --> I{"docker run"}
    I --> J[//c/ibex-master:/ibex\n//c/ibex-tools:/tools]
    J --> A
    J --> E
    J --> F
    J --> G
    J --> H
    E --> K[hello_test.elf]
    F --> L[Vibex_simple_system]
    G --> L
    K --> M[hello_test.vmem]
    L --> N[Simulation]
    N --> O[ibex_simple_system.log]
    O --> D
```

### Data Flow Diagram

```mermaid
flowchart LR
    subgraph "Build Host"
        SRC[hello_test.c] -->|make| ELF[hello_test.elf]
        ELF -->|objcopy| VMEM[hello_test.vmem]
        RVG[RISCV GCC] --> ELF
        RTL[ibex_top.sv] --> SIM[Sim build]
        VLT[Verilator] --> SIM
        FUSESOC[Fusesoc] --> SIM
    end
    
    subgraph "Container Volume Mounts"
        direction TB
        H1[//c/ibex-master] --> V
        H2[//c/ibex-tools] --> V
        V --> C[D:\ibex-master]
    end
    
    subgraph "Simulation"
        VEB[Vibex_simple_system] -->|--raminit| VMEM
        TRA[trace log] --> LOG[ibex_simple_system.log]
    end
```

---

## Quick Start

### First time setup

```bash
cd C:\ibex-master
./run_ibex.sh                 # Takes 2-3 minutes (container, tools, build)
```

### Subsequent runs

```bash
# After tools are cached in C:\ibex-tools
./run_ibex.sh                 # 10-30 seconds
```

### Different Ibex configurations

| Config | ISA | Performance | Verification |
|--------|-----|-------------|--------------|
| `small` | RV32IMC | 2.47 CoreMark/MHz | ✅ Green |
| `micro` | RV32EC | 0.90 CoreMark/MHz | ⚠️ Amber |
| `maxperf` | RV32IMC + Branch ALU + Writeback | 3.13 CoreMark/MHz | ✅ Green |
| `maxperf-pmp-bmfull` | RV32IMB + 16 PMP | 3.13 CoreMark/MHz | ✅ Green |

```bash
./run_ibex.sh hello_test maxperf
./run_ibex.sh hello_test maxperf-pmp-bmfull
```

---

## Detailed Procedure

### Step 1: Verify Docker Desktop is running

```powershell
docker ps
```

Expected output:
```
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

If empty, open Docker Desktop (`C:\Users\vikas\AppData\Local\Programs\DockerDesktop\Docker Desktop.exe`) and wait for the whale icon to become solid.

### Step 2: Run the simulation

```bash
cd C:\ibex-master
MSYS_NO_PATHCONV=1 ./run_ibex.sh
```

For non-Git-Bash terminals (PowerShell):

```powershell
set MSYS_NO_PATHCONV=1
.\run_ibex.sh
```

### Step 3: Verify output

```bash
type ibex_simple_system.log
```

Expected:

```
Hello simple system
DEADBEEF
BAADF00D
Tick!
Tock!
Tick!
Tock!
Tick!
```

---

## Docker Build Environment

The `run_ibex.sh` script creates the following environment inside an `ubuntu:22.04` container:

### System packages

```bash
make autoconf g++ flex bison libelf-dev wget xz-utils \
  ca-certificates python3 python3-pip python3-yaml \
  device-tree-compiler srecord zlib1g-dev git clang-format
```

### RISC-V Toolchain

| Component | Version | Path in Container |
|-----------|---------|-------------------|
| GCC | 10.2.0 | `/tools/riscv/bin` |
| Binutils | 2.35 | `/tools/riscv/bin` |
| GCC specs | RV32IMCB | `/tools/riscv/riscv32-unknown-elf/bin` |

Cache location on Windows: `C:\ibex-tools\riscv\`

### Verilator

| Component | Version |
|-----------|---------|
| Verilator | v4.210 |
| Include path | `/tools/verilator/v4.210/share/verilator/include` |

Cache location: `C:\ibex-tools\verilator\v4.210\`

### Python packages

```bash
fusesoc==2.4.3 packaging dvsim==1.52.0
```

---

## Understanding the Output Files

### `ibex_simple_system.log`

Contains the serial console output from the simulated program:

```
Hello simple system
DEADBEEF
BAADF00D
Tick!
Tock!
```

### `trace_core_00000000.log`

Instruction-level execution trace (generated when `u_ibex_tracer` is enabled):

| Time | Cycle | PC | Insn | Decoded |
|------|-------|-----|------|---------|
| 20 | 6 | 0x00100080 | 2c60006f | jal x0,100346 |
| 24 | 8 | 0x00100346 | 00000093 | addi x1,x0,0 |
| ... | ... | ... | ... | ... |

### Build artifacts

```
build/
└── lowrisc_ibex_ibex_simple_system_0/
    └── sim-verilator/
        ├── Vibex_simple_system          # Executable simulator
        ├── Vibex_simple_system.vcd      # Waveform (if --trace enabled)
        └── trace_core_00000000.log      # Execution trace
```

---

## Available Configurations

### Ibex Configs (defined in `ibex_configs.yaml`)

```mermaid
graph LR
    A[small] -->|RV32IMC| B[Performance: 2.47/CLK]
    C[micro] -->|RV32EC| B
    D[maxperf] -->|RV32IMC+BALU| B
    E[maxperf-pmp-bmfull] -->|RV32IMB| B
```

### Build targets

| Target | Description |
|--------|-------------|
| `ibex_simple_system` | Full Simple System (CPU + UART + Timer) |
| `ibex_core` | Core only (no peripherals) |
| `ibex_core_tracing` | Core with execution tracing |
| `tb_cs_registers` | CS-register testbench |

---

## Troubleshooting

### Common errors

| Error | Cause | Fix |
|-------|-------|-----|
| `docker: cannot connect to the daemon` | Docker Desktop not running | Start Docker Desktop, wait for whale → solid |
| `No module named 'packaging'` | Missing Python package | Script now installs it automatically |
| `fatal error: libelf.h: No such file or directory` | Missing system header | Scripts now install `libelf-dev` |
| `bash: C:/Program Files/Git/ibex/...: No such file or directory` | MSYS path mangling | Prefix with `MSYS_NO_PATHCONV=1` |

### Debug: Run container interactively

```bash
docker run --rm -it \
  -v "//c/ibex-master:/ibex" -v "//c/ibex-tools:/tools" -w //ibex \
  ubuntu:22.04 bash

# Inside container:
export PATH=/tools/riscv/bin:/tools/verilator/v4.210/bin:$PATH
cd /ibex
ls build/lowrisc_ibex_ibex_simple_system_0/sim-verilator/
```

### Clear cache and rebuild

```bash
# Remove all cached tools
rm -rf C:\ibex-tools\*

# Clean Docker build artifacts
rm -rf /c/ibex-master/build/

# Re-run
.\run_ibex.sh
```

---

## Reference Links

- 📖 [Ibex User Manual](https://ibex-core.readthedocs.io/)
- 📖 [Ibex on ReadTheDocs](https://ibex-core.readthedocs.io/en/latest/)
- 🐱 [Ibex GitHub Repository](https://github.com/lowRISC/ibex)
- 🐱 [Ibex Demo System](https://github.com/lowrisc/ibex-demo-system)
- 🐱 [lowRISC Ibex Repo](https://github.com/Vikas79-gif/ibex-master)
- 🖥️ [Docker Desktop for Windows](https://docs.docker.com/desktop/windows/)

---

## Scripts

### `run_ibex.sh` — Quick run

```bash
./run_ibex.sh [program] [config]

# Examples:
./run_ibex.sh                    # hello_test, "small" (defaults)
./run_ibex.sh hello_test maxperf
./run_ibex.sh csr_test micro
```

### `setup_run.sh` — Full setup (first time or fresh environment)

```bash
./setup_run.sh  # Installs everything from scratch
```

---

*Generated with [Claude Code](https://claude.com/claude-code)*