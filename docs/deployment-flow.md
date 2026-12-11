# Ibex Deployment Flow

## Visual Deployment Overview

```
┌─────────────────────────────────────────────────────────────────────┐
│                        WINDOWS HOST                                  │
│  ┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐ │
│  │  ibex-master/   │    │  C:\ibex-tools/  │    │  docker ps     │ │
│  │  run_ibex.sh ──►│    │  riscv/         │    │  (monitor)     │ │
│  │  setup_run.sh ──┼───►│  verilator/     │◄───┼── docker logs  │ │
│  │  DEPLOYMENT.md │    │  (cached)       │    │                 │ │
│  └─────────────────┘    └──────────────────┘    └─────────────────┘ │
│                               │                                   │
│  ┌─────────────────┐          ▼                     ┌─────────────┐ │
│  │                 │    ┌───────────┐               │             │ │
│  │   Docker        │    │ Mount     │               │   Output    │ │
│  │   Container     │◄──►│ Volumes   │               │  Files      │ │
│  │   Ubuntu 22.04  │    │           │               │             │ │
│  │                 │    │           │               │             │ │
│  └────────┬────────┘    └─────┬─────┘               └─────┬───────┘ │
│           │                   │                           │         │
│  ┌────────▼────────┐   ┌──────▼──────┐          ┌─────────▼───────┐ │
│  │  /ibex          │   │ /tools      │          │ Output Files    │ │
│  │                 │   │             │          │                 │ │
│  │  ┌───────────┐  │   │  ┌───────┐  │          │  ibex_simple_   │ │
│  │  │ setup_run │  │   │  │RISC-V │  │          │  system.log     │ │
│  │  │ run_ibex  │──┼──►│  │GCC    │──┼──┐      │  ┌─────────────┐ │ │
│  │  │ MAKE      │  │   │  │10.2.0 │  │  │      │  │Hello simple │ │ │
│  │  │ FUSESOC   │  │   │  └───────┘  │  │      │  │system       │ │ │
│  │  │ VERILATOR │──┼──►│           │  │      │  │DEADBEEF     │ │ │
│  │  │ PYTHON    │  │   │  ┌───────┐  │  │      │  │BAADF00D     │ │ │
│  │  └───────────┘  │   │  │VERI-  │  │  │      │  │Tick!/Tock!  │ │ │
│  │                 │   │  │LATOR  │  │  │      │  └─────────────┘ │ │
│  │  ┌───────────┐  │   │  │4.210  │  │  │      │  ┌─────────────┐ │ │
│  │  │ RTL Code  │  │   │  └───────┘  │  │      │  │trace_core   │ │ │
│  │  │           │  │   │             │  │      │  │.log          │ │ │
│  │  │ hello_test│──┼──►│  ┌───────┐  │  │      │  └─────────────┘ │ │
│  │  │           │  │   │  │PYTHON │  │  │      │  ┌─────────────┐ │ │
│  │  │ ibex_top  │  │   │  │packaging│  │      │  │Vibex_simple │ │ │
│  │  │           │  │   │  └───────┘  │  │      │  │_system       │ │ │
│  │  └───────────┘  │   │             │  │      │  │(executable) │ │ │
│  │                 │   │             │  │      │  └─────────────┘ │ │
│  └─────────────────┘   └──────┬──────┘  │      └─────────────────┘ │
│                                │         │                          │
│                                ▼         ▼                          │
│  ┌─────────────────────────────────────────────────────────────────┐  │
│  │                    LINUX BUILD ENVIRONMENT                     │  │
│  │  ibex_top.sv ───┐                                               │  │
│  │  ibex_core.sv ───┼──► Verilator 4.210 ──► Vibex_simple_system  │  │
│  │  simple_system ──┘                           (executable)       │  │
│  │                                                                 │  │
│  │  hello_test.c ──► riscv32-unknown-elf-gcc ──► hello_test.vmem  │  │
│  └─────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

## Deployment Pipeline

```
Source Code (C/SV) ──► Toolchain (GCC) ──► Object Files ──► VMEM
      │                    │                    │           │
      │       ┌────────────┘                    │           │
      │       │                                 │           │
      │  ┌────▼────┐                    ┌───────▼──────┐    │
      │  │  RISC-V │                    │ Fusesoc      │    │
      │  │  GCC    │                    │ + Verilator  │    │
      │  │ 10.2.0  │                    │ 4.210        │    │
      │  └────┬────┘                    └───────┬──────┘    │
      │       │                                 │           │
      └───────┼─────────────────────────────────┼───────────┘
              │                                 │
              ▼                                 ▼
    ┌──────────────────┐              ┌──────────────────┐
    │  hello_test.elf  │              │  Simulator       │
    │  (baremetal)     │─────────────►│  (Vibex)         │
    └──────────────────┘              └────────┬─────────┘
                                                │
                                                ▼
                                      ┌──────────────────┐
                                      │  Simulation      │
                                      │  Output           │
                                      └────────┬─────────┘
                                             │
                    ┌──────────────────────┼──────────────────────┐
                    │                      │                      │
                    ▼                      ▼                      ▼
            ┌─────────────┐      ┌─────────────┐      ┌─────────────┐
            │ ibex_simple │      │ trace_core  │      │ Performance │
            │ _system.log │      │ .log        │      │ Counters    │
            └─────────────┘      └─────────────┘      └─────────────┘
```

## Deployment Summary

| Stage | Duration | Key Output |
|-------|----------|------------|
| Docker setup | 30s | Ubuntu container |
| Tool installation | 60s | RISC-V GCC + Verilator |
| Source compile | 45s | hello_test.vmem |
| RTL build | 2-3 min | Vibex_simple_system |
| Simulation | 0.05s | Logs + trace |

**Total Deployment Time: ~3-5 minutes (first run), ~10s (cached)**