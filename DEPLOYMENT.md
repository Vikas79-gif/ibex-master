# Ibex RISC-V CPU Deployment Guide

This document provides comprehensive deployment instructions for the Ibex RISC-V CPU core across different platforms, including the Simple System simulation.

---

## Table of Contents

1. [Table of Contents](#table-of-contents)
2. [Deployment Overview](#deployment-overview)
3. [Prerequisites](#prerequisites)
4. [Deployment Procedure](#deployment-procedure)
5. [Post-Deployment Verification](#post-deployment-verification)
6. [Common Deployment Scenarios](#common-deployment-scenarios)
7. [Troubleshooting](#troubleshooting)
8. [Reference Links](#reference-links)

---

## Deployment Overview

```mermaid
graph TD
    subgraph "Development Environment"
        A[Source Code] --> B[Build System]
        B --> C[Docker Container]
        C --> D[Simulation]
        D --> E[Verification]
    end
    
    subgraph "Artifacts Produced"
        E --> F[hello_test.elf]
        E --> G[hello_test.vmem]
        E --> H[trace_core.log]
        E --> I[Vibex_simple_system]
    end
```

### Deployment Flow

```mermaid
flowchart LR
    A[Check Prerequisites] --> B[Build Docker Image]
    B --> C[Install Dependencies]
    C --> D[Compile RISC-V GCC]
    D --> E[Build Verilator]
    E --> F[Run Fusesoc]
    F --> G[Compile hello_test]
    G --> H[Build Simulator]
    H --> I[Run Simulation]
    I --> J[Verify Output]
    J --> K{Deploy Ready?}
    K -->|Yes| L[Generate Reports]
    K -->|No| M[Troubleshoot]
    L --> N[Archive Artifacts]
    M --> A
```

---

## Prerequisites

### System Requirements

| Component | Minimum | Recommended | Purpose |
|-----------|---------|-------------|---------|
| Docker Desktop | 4.0+ | 4.20+ | Container runtime |
| WSL2 | Enabled | Enabled | Linux compatibility |
| RAM | 4 GB | 8 GB+ | Build acceleration |
| Disk Space | 5 GB | 10 GB | Artifacts + cache |
| CPU | 2 cores | 4+ cores | Parallel compilation |

### Verification Commands

```powershell
# Check Docker
docker --version
docker ps

# Check available resources
wsl -e free -h
wsl -e df -h /
```

---

## Deployment Procedure

### Step 1: Verify Docker Desktop is Running

```powershell
docker ps
```

Expected output:
```
CONTAINER ID   IMAGE     COMMAND   CREATED   STATUS    PORTS     NAMES
```

If empty, open Docker Desktop (`C:\Users\vikas\AppData\Local\Programs\DockerDesktop\Docker Desktop.exe`) and wait for the whale icon to become solid.

### Step 2: Execute the Deployment Script

```bash
cd C:\ibex-master
MSYS_NO_PATHCONV=1 ./run_ibex.sh
```

For non-Git-Bash terminals (PowerShell):

```powershell
$env:MSYS_NO_PATHCONV=1
.\run_ibex.sh
```

### Step 3: Monitor Build Progress

The script will:

```
╔══════════════════════════════════════════════════════════════════╗
║     Ibex RISC-V CPU Simulation Runner                              ║
╚══════════════════════════════════════════════════════════════════╝

Program:    hello_test
Config:     small
Docker:     ubuntu:22.04 (with toolchain cache)

Checking Docker availability...
Docker is available.
```

### Step 4: Verify Successful Completion

Look for:

```
Simulation statistics
=====================
Executed cycles:  13268
Wallclock time:    0.051 s
Simulation speed: 260157 cycles/s

=== SUCCESS ===
```

---

## Post-Deployment Verification

### Check Output Files

```bash
# View simulation output
type ibex_simple_system.log

# View execution trace (first 10 lines)
head -10 trace_core_00000000.log

# Check built artifacts
dir build\lowrisc_ibex_ibex_simple_system_0\sim-verilator\Vibex_simple_system.exe
```

Expected `ibex_simple_system.log`:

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

### Verify Build Artifacts

```mermaid
graph TD
    A[Simulation Output] --> B[ibex_simple_system.log]
    A --> C[trace_core_00000000.log]
    A --> D[Vibex_simple_system]
    A --> E[hello_test.vmem]
    
    B --> B1{Contains "Hello simple system"}
    B --> B2{Contains "DEADBEEF"}
    B --> B3{Contains "BAADF00D"}
    B --> B4{Contains "Tick!/Tock!"}
    
    C --> C1{Execution trace generated}
    D --> D1{Executable exists}
    E --> E1{VMEM file valid}
```

---

## Common Deployment Scenarios

### Scenario 1: Clean Deployment (First Time)

```bash
# Remove any cached tools
rm -rf C:\ibex-tools\*

# Clean previous builds
rm -rf C:\ibex-master\build

# Run fresh deployment
./run_ibex.sh
```

**Expected time:** 3-5 minutes

### Scenario 2: Incremental Deployment (Fastest)

```bash
# Tools already cached from previous runs
./run_ibex.sh
```

**Expected time:** 10-30 seconds

### Scenario 3: Different Ibex Configuration

```bash
# Run with maxperf configuration
./run_ibex.sh hello_test maxperf
```

| Config | ISA | Performance | Verification |
|--------|-----|-------------|--------------|
| `small` | RV32IMC | 2.47 CoreMark/MHz | ✅ Green |
| `micro` | RV32EC | 0.90 CoreMark/MHz | ⚠️ Amber |
| `maxperf` | RV32IMC+BALU | 3.13 CoreMark/MHz | ✅ Green |
| `maxperf-pmp-bmfull` | RV32IMB | 3.13 CoreMark/MHz | ✅ Green |

---

## Troubleshooting

### Error Quick Reference

| Error | Cause | Solution |
|-------|-------|----------|
| `Docker daemon not reachable` | Docker not started | Start Docker Desktop |
| `libelf.h: No such file` | Missing header | Script now installs `libelf-dev` |
| `No module named 'packaging'` | Missing Python package | Script now installs `packaging` |
| Build timeout | Slow machine | Wait longer, check resources |

### Debug: Run Container Interactively

```bash
docker run --rm -it \
  -v "//c/ibex-master:/ibex" -v "//c/ibex-tools:/tools" -w //ibex \
  ubuntu:22.04 bash

# Inside container:
export PATH=/tools/riscv/bin:/tools/verilator/v4.210/bin:$PATH
cd /ibex
ls build/lowrisc_ibex_ibex_simple_system_0/sim-verilator/
```

### Check Build Cache

```bash
dir C:\ibex-tools
├── riscv\       # RISC-V toolchain (~500 MB)
│   └── bin\
├── verilator\   # Verilator (~200 MB)
│   └── v4.210\      └── bin\
```

---

## Reference Links

- 📖 [Ibex User Manual](https://ibex-core.readthedocs.io/en/latest/)
- 🐱 [Ibex GitHub Repository](https://github.com/lowRISC/ibex)
- 🐱 [Your Fork](https://github.com/Vikas79-gif/ibex-master)
- 🐱 [Ibex Demo System](https://github.com/lowrisc/ibex-demo-system)
- 🐳 [Docker Desktop](https://docs.docker.com/desktop/windows/)

---

## Deployment Summary

| Step | Status | Time |
|------|--------|------|
| Prerequisites ✓ | Docker Desktop running | N/A |
| Tools Installation | RISC-V GCC + Verilator | 30s (first run) |
| Build Simulation | Fusesoc + Verilator | 45s |
| Run Simulation | Vibex_simple_system | 0.05s |
| **Total** | **All complete** | **~2 min** |

---

*Generated with [Claude Code](https://claude.com/claude-code)*