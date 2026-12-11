# Ibex Deployment Flow

## Visual Deployment Overview (Dark Theme)

<div align="center">

### 🚀 Deployment Pipeline

```
╔══════════════════════════════════════════════════════════════════════════════╗
║                         🚀 IBEX DEPLOYMENT PIPELINE 🚀                       ║
╠══════════════════════════════════════════════════════════════════════════════╣
║                                                                              ║
║   🌐 WINDOWS HOST                                                           ║
║   ┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐          ║
║   │  ibex-master/   │    │  C:\ibex-tools/  │    │  docker ps     │          ║
║   │  run_ibex.sh ──►│    │  riscv/         │    │  (monitor)     │          ║
║   │  setup_run.sh ──┼───►│  verilator/     │◄───┼── docker logs  │          ║
║   │  DEPLOYMENT.md │    │  (cached)       │    │                 │          ║
║   └─────────────────┘    └──────────────────┘    └─────────────────┘          ║
║         │                         │                         │                  ║
║         └──────────────┬──────────┴─────────────────────────┴─────┐            ║
║                        ▼                                        ▼              ║
║   ┌─────────────────────────────────────────────────────────────────────┐    ║
║   │                   🐳 DOCKER CONTAINER (Ubuntu 22.04)              │    ║
║   │                                                                     │    ║
║   │   🔨 /ibex (mounted from Windows host)                            │    ║
║   │   ┌───────────────────────────────────────────────────────────┐   │    ║
║   │   │ BUILD STAGES                                                │   │    ║
║   │   │                                                             │   │    ║
║   │   │   [1] MAKE: hello_test compilation                         │   │    ║
║   │   │        hello_test.c ──► hello_test.elf ──► hello_test.vmem │   │    ║
║   │   │                                                             │   │    ║
║   │   │   [2] FUSESOC + VERILATOR: RTL build                       │   │    ║
║   │   │        ibex_top.sv ──► Vibex_simple_system (executable)   │   │    ║
║   │   │                                                             │   │    ║
║   │   │   [3] SIMULATION: Run executable                          │   │    ║
║   │   │        Vibex_simple_system --raminit hello_test.vmem      │   │    ║
║   │   └───────────────────────────────────────────────────────────┘   │    ║
║   │                                                                     │    ║
║   │   🛠️ /tools (cached from previous builds)                          │    ║
║   │   ├── riscv/         (RISC-V GCC 10.2.0)                          │    ║
║   │   └── verilator/v4.210/ (Verilator 4.210)                       │    ║
║   │                                                                     │    ║
║   └─────────────────────────────────────────────────────────────────────┘    ║
║                                                                              ║
║   ┌─────────────────────────────────────────────────────────────────────┐    ║
║   │                   📦 OUTPUT ARTIFACTS                               │    ║
║   │                                                                     │    ║
║   │   📄 ibex_simple_system.log      ⏱️  0.05s runtime                │    ║
║   │      "Hello simple system"          "DEADBEEF"          "BAADF00D"   │    ║
║   │      "Tick!" / "Tock!" (timer)                                     │    ║
║   │                                                                     │    ║
║   │   📋 trace_core_00000000.log     📊 13,268 cycles                │    ║
║   │      Instruction-by-instruction trace                               │    ║
║   │                                                                     │    ║
║   │   🔧 Vibex_simple_system         📈 192,290 cycles/sec           │    ║
║   │      C++ executable (Verilator-generated)                           │    ║
║   │                                                                     │    ║
║   │   💾 hello_test.vmem             🏗️  Build artifacts             │    ║
║   │      Memory image (hex values)        build/.../sim-verilator/    │    ║
║   └─────────────────────────────────────────────────────────────────────┘    ║
║                                                                              ║
╚══════════════════════════════════════════════════════════════════════════════╝
```

</div>

---

## ⚙️ Deployment Pipeline

<div align="center">

```
                    🔧 TOOLCHAIN PIPELINE
┌──────────────────────────────────────────────────────────────────────────────┐
│                                                                              │
│   📥 SOURCE CODE                        📤 BUILD OUTPUT                   │
│                                                                              │
│   ┌─────────────────┐                     ┌─────────────────┐              │
│   │  RTL Files      │                     │                 │              │
│   │  ibex_top.sv    │ ────────────────►   │ hello_test.elf  │              │
│   │  ibex_core.sv   │                     │ hello_test.vmem │              │
│   │  simple_system  │ ───────────────────►│                 │              │
│   └─────────────────┘                     └─────────────────┘              │
│           │                                           │                      │
│           │  ╔═══════════════════════════════════════╗ │                      │
│           │  ║     RISC-V CROSS-COMPILER (GCC)       ║ │                      │
│           │  ║     10.2.0 (RV32IMCB toolchain)       ║ │                      │
│           │  ╚═══════════════════════════════════════╝ │                      │
│           │                                           │                      │
│           ▼                                           ▼                      │
│   ┌─────────────────┐    ══════════════════════════════════════    ┌─────────┐ │
│   │  Build Script   │──►║  MAKE + FUSEOC + VERILATOR 4.210  ║──►   │ Simulator│ │
│   │  (run_ibex.sh)  │    ║  SystemVerilog → C++ → Binary   ║    │ (Vibex)  │ │
│   └─────────────────┘    ══════════════════════════════════════    └─────────┘ │
│           │                                           │                    │
│           │                                           ▼                    │
│           │                                  ┌─────────────────┐               │
│           │                                  │  Vibex_simple_  │               │
│           │                                  │  system (exe)   │               │
│           │                                  └─────────────────┘               │
│           └───────────────────────────────────────────┘                    │
│                      (execution step)                                      │
│                                                                              │
└──────────────────────────────────────────────────────────────────────────────┘

                    📊 SIMULATION OUTPUT
┌──────────────────────────────────────────────────────────────────────────────┐
│                                                                              │
│   ┌─────────────┐     ┌─────────────┐     ┌─────────────┐                   │
│   │   Console   │     │   Trace     │     │Performance  │                   │
│   │   Output    │     │   Log       │     │   Counters  │                   │
│   │             │     │             │     │             │                   │
│   │  Hello      │     │  PC,Insn,   │     │  Cycles:    │                   │
│   │  DEADBEEF   │     │  Regs,Mem   │     │  13,268     │                   │
│   │  BAADF00D   │     │  time-stamp │     │  261 instr  │                   │
│   │  Tick/Tock  │     │             │     │  ~260k/s    │                   │
│   └─────────────┘     └─────────────┘     └─────────────┘                   │
│                                                                              │
└──────────────────────────────────────────────────────────────────────────────┘
```

</div>

---

## ⏱️ Build Timeline

<div align="center">

```
🔄  FIRST RUN (≈3-5 minutes)
┌─────────────────────────────────────────────────────────────────────────────┐
│  Phase 1: Environment Setup (≈15s)                                          │
│  ├─ apt-get update & install deps                                          │
│  ├─ pip install fusesoc, packaging                                        │
│  └─ export PATH for RISC-V + Verilator                                    │
│                                                                              │
│  Phase 2: Tool Installation (≈30s)                                          │
│  ├─ RISC-V GCC toolchain download & extract (cached)                      │
│  └─ Verilator 4.210 download & extract (cached)                            │
│                                                                              │
│  Phase 3: Source Build (≈45s)                                               │
│  ├─ hello_test.c compilation → hello_test.elf                               │
│  └─ ELF → VMEM (memory image generation)                                   │
│                                                                              │
│  Phase 4: RTL Simulation Build (≈2-3 min)                                   │
│  ├─ Fusesoc prepares all SystemVerilog files                               │
│  ├─ Verilator compiles RTL → C++                                           │
│  └─ C++ compilation → Vibex_simple_system executable                     │
│                                                                              │
│  Phase 5: Simulation Execution (≈0.05s)                                     │
│  ├─ Load hello_test.vmem into simulator                                    │
│  ├─ Execute 13,268 CPU cycles                                              │
│  └─ Generate output logs and trace                                         │
└─────────────────────────────────────────────────────────────────────────────┘

⚡  SUBSEQUENT RUNS (≈10s total)
┌─────────────────────────────────────────────────────────────────────────────┐
│  Only recompile changed files                                               │
│  ├─ hello_test already built                                               │
│  ├─ Vibex_simple_system from cache                                         │
│  └─ Run simulation ≈0.05s                                                  │
└─────────────────────────────────────────────────────────────────────────────┘
```

</div>

---

## 📊 Build Summary Table

<div align="center">

| Stage | Duration | Key Output | Status |
|-------|----------|------------|--------|
| **Environment Setup** | ~15s | Docker container | 🟢 Complete |
| **Tool Installation** | ~30s | GCC 10.2.0, Verilator 4.210 | 🟢 Complete |
| **Source Compile** | ~45s | `hello_test.elf`, `.vmem` | 🟢 Complete |
| **RTL Build** | ~2-3 min | `Vibex_simple_system` | 🟢 Complete |
| **Simulation** | ~0.05s | Logs, trace | 🟢 Complete |
| **Total (First Run)** | **~3-5 min** | All artifacts | 🎉 Done |

</div>

---

## 🧪 Configuration Matrix

<div align="center">

```
┌─────────────────┬───────────┬─────────────┬────────────────┬──────────────┐
│ Config          │ ISA       │ Performance │ Multiplier     │ Verification │
├─────────────────┼───────────┼─────────────┼────────────────┼──────────────┤
│ micro           │ RV32EC    │ 0.90/MHz    │ 3-cycle        │ ⚠️ Amber     │
│ small (default) │ RV32IMC   │ 2.47/MHz    │ 3-cycle        │ ✅ Green     │
│ maxperf         │ RV32IMC   │ 3.13/MHz    │ 1-cycle+BALU   │ ✅ Green     │
│ maxperf-pmp     │ RV32IMB   │ 3.13/MHz    │ 1-cycle+BALU   │ ✅ Green     │
└─────────────────┴───────────┴─────────────┴────────────────┴──────────────┘
```

</div>

---

## ✅ Success Criteria

<div align="center">

```
┌─────────────────────────────────────────────────────────────────────────────┐
│  [✓] Docker container runs Ubuntu 22.04                                     │
│  [✓] RISC-V GCC 10.2.0 available                                           │
│  [✓] Verilator 4.210 available                                               │
│  [✓] Fusesoc 2.4.3 configured                                              │
│  [✓] hello_test compiled successfully                                        │
│  [✓] Vibex_simple_system executable built                                    │
│  [✓] Simulation completes without error                                    │
│  [✓] ibex_simple_system.log contains expected output                       │
│  [✓] 13,268 cycles executed in <1s                                         │
└─────────────────────────────────────────────────────────────────────────────┘
```

</div>

---

## Color Legend Reference

| Symbol | Meaning |
|--------|---------|
| 🟢 | Success / Complete |
| ⚠️ | Warning / Amber (needs attention) |
| ⚠️ | Amber (experimental) |
| ✅ | Green (verified) |
| 🔧 | Tool / Build Command |
| 📥 | Input / Source |
| 📤 | Output / Artifact |
| 📊 | Data / Results |
| ⏱️ | Timeline / Duration |
| 🐳 | Docker / Container |
| 🌐 | Host System |
| 🔨 | Build Process |

---

*Generated with [Claude Code](https://claude.com/claude-code) • Ibex RISC-V CPU Deployment Guide*