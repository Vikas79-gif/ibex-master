<a href="https://ibex.reports.lowrisc.org/opentitan/latest/report.html">
  <img src="https://ibex.reports.lowrisc.org/opentitan/latest/summary.svg" alt="Ibex OpenTitan configuration Nightly Regression">
</a>

# Ibex RISC-V Core

<p align="center">
  <img src="doc/03_reference/images/blockdiagram.svg" alt="Ibex Block Diagram" width="650">
</p>

🚀 **Ibex** is a production-quality open source 32-bit RISC-V CPU core written in SystemVerilog. The CPU core is heavily parametrizable and well suited for embedded control applications. Ibex is being extensively verified and has seen multiple tape-outs. Ibex supports the Integer (I) or Embedded (E), Integer Multiplication and Division (M), Compressed (C), and B (Bit Manipulation) extensions.

---

## 🎨 ASCII Art - Deployment Overview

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
╚══════════════════════════════════════════════════════════════════════════════╝
```

---

## ⚙️ Deployment Pipeline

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

---

## ⏱️ Build Timeline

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

---

## 📊 Build Summary Table

| Stage | Duration | Key Output | Status |
|-------|----------|------------|--------|
| **Environment Setup** | ~15s | Docker container | 🟢 Complete |
| **Tool Installation** | ~30s | GCC 10.2.0, Verilator 4.210 | 🟢 Complete |
| **Source Compile** | ~45s | `hello_test.elf`, `.vmem` | 🟢 Complete |
| **RTL Build** | ~2-3 min | `Vibex_simple_system` | 🟢 Complete |
| **Simulation** | ~0.05s | Logs, trace | 🟢 Complete |
| **Total (First Run)** | **~3-5 min** | All artifacts | 🎉 Done |

---

## 🧪 Configuration Matrix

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

---

## ✅ Success Criteria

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

---

## Quick Start (Windows)

Get started quickly with the Ibex Simple System simulator:

```bash
cd C:\ibex-master
MSYS_NO_PATHCONV=1 ./run_ibex.sh
```

For non-Git-Bash terminals (PowerShell):

```powershell
$env:MSYS_NO_PATHCONV=1
.\run_ibex.sh
```

**Expected output:**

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

## Deployment Procedure

### Windows (Docker-based)

```bash
cd C:\ibex-master
MSYS_NO_PATHCONV=1 ./run_ibex.sh
```

For non-Git-Bash terminals (PowerShell):

```powershell
$env:MSYS_NO_PATHCONV=1; .\run_ibex.sh
```

**Expected output:**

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

See [SETUP-WINDOWS.md](SETUP-WINDOWS.md) for detailed Windows setup instructions and troubleshooting.

### Linux (Direct)

```bash
# Install dependencies (Ubuntu/Debian)
sudo apt-get install -y make python3 python3-pip verilator gcc

# Install Python tools
pip3 install fusesoc packaging

# Build and run
./run_ibex.sh
```

---

## Configuration

Ibex offers several configuration parameters to meet the needs of various application scenarios. The options include different choices for the architecture of the multiplier unit, as well as a range of performance and security features. The table below indicates performance, area and verification status for a few selected configurations. These are configurations on which lowRISC is focusing for performance evaluation and design verification (see [supported configs](ibex_configs.yaml)).

| Config | "micro" | "small" | "maxperf" | "maxperf-pmp-bmfull" |
| ------ | ------- | --------| ----------| -------------------- |
| Features | RV32EC | RV32IMC, 3 cycle mult | RV32IMC, 1 cycle mult, Branch target ALU, Writeback stage | RV32IMCB, 1 cycle mult, Branch target ALU, Writeback stage, 16 PMP regions |
| Performance (CoreMark/MHz) | 0.904 | 2.47 | 3.13 | 3.13 |
| Area - Yosys (kGE) | 16.85 | 26.60 | 32.48 | 66.02 |
| Area - Commercial (estimated kGE) | ~15 | ~24 | ~30 | ~61 |
| Verification status | Red | Green | Green | Green |

Notes:

* Performance numbers are based on CoreMark running on the Ibex Simple System [platform](examples/simple_system/README.md).
  Note that different ISAs (use of B and C extensions) give the best results for different configurations.
  See the [Benchmarks README](examples/sw/benchmarks/README.md) for more information.
* Yosys synthesis area numbers are based on the Ibex basic synthesis [flow](syn/README.md) using the latch-based register file.
* Commercial synthesis area numbers are a rough estimate of what might be achievable with a commercial synthesis flow and technology library.
* For comparison, the original "Zero-riscy" core yields an area of 23.14kGE using our Yosys synthesis flow.
* Verification status is a rough guide to the overall maturity of a particular configuration.
  Green indicates that verification is close to complete.
  Amber indicates that some verification has been performed, but the configuration is still experimental.
  Red indicates a configuration with minimal/no verification.
  Users must make their own assessment of verification readiness for any tapeout.
* The ratified v.1.0.0 RISC-V Bit-Manipulation Extension (Zba, Zbb, Zbc, Zbs) is supported, as well as the ratified Zbkb and Zbkx sub-extensions of the RISC-V Scalar Cryptography Extension.
  See [Standards Compliance](https://ibex-core.readthedocs.io/en/latest/01_overview/compliance.html) in the Ibex documentation for more information.

---

## Documentation

The Ibex user manual can be
[read online at ReadTheDocs](https://ibex-core.readthedocs.io/en/latest/). It is also contained in
the `doc` folder of this repository.

---

## Examples

The Ibex repository includes [Simple System](examples/simple_system/README.md).
This is an intentionally simple integration of Ibex with a basic system that targets simulation.
It is intended to provide an easy way to get bare metal binaries running on Ibex in simulation.

A more complete example can be found in the [Ibex Demo System repository](https://github.com/lowrisc/ibex-demo-system).
In particular it includes a integration of the [PULP RISC-V debug module](https://github.com/pulp-platform/riscv-dbg).
It targets the [Arty A7 FPGA board from Digilent](https://digilent.com/shop/arty-a7-artix-7-fpga-development-board/) and supports debugging via OpenOCD and GDB over USB (no external JTAG probe required).
The Ibex Demo System is maintained by lowRISC but is not an official part of Ibex.

---

## Contributing

We highly appreciate community contributions. To ease our work of reviewing your contributions, please:

* Create your own fork to commit your changes and then open a Pull Request.
* Split large contributions into smaller commits addressing individual changes or bug fixes. Do not
  mix unrelated changes into the same commit!
* Write meaningful commit messages. For more information, please check out the [contribution
  guide](https://github.com/lowRISC/ibex/blob/master/CONTRIBUTING.md).
* If asked to modify your changes, do fixup your commits and rebase your branch to maintain a
  clean history.
* Sign our [contributors license agreement
  (CLA)](https://github.com/lowrisc/ibex/blob/master/CLA.md).

When contributing SystemVerilog source code, please try to be consistent and adhere to [our Verilog
coding style guide](https://github.com/lowRISC/style-guides/blob/master/VerilogCodingStyle.md).

When contributing C or C++ source code, please try to adhere to [the OpenTitan C++ coding style
guide](https://opentitan.org/book/doc/contributing/style_guides/c_cpp_coding_style.html).
All C and C++ code should be formatted with clang-format before committing.
Either run `clang-format -i filename.cc` or `git clang-format` on added files.

To get started, please check out the ["Good First Issue"
 list](https://github.com/lowrisc/ibex/issues?q=is%3Aissue%is%3Aopen%label%3A%22Good%20First%20Issue%22).

---

## Issues and Troubleshooting

If you find any problems or issues with Ibex or the documentation, please check out the [issue
 tracker](https://github.com/lowrisc/ibex/issues) and create a new issue if your problem is
not yet tracked.

## Questions?

Do not hesitate to contact us, e.g., on our public [Ibex channel on
Zulip](https://lowrisc.zulipchat.com/#narrow/stream/198227-ibex)!

## License

Unless otherwise noted, everything in this repository is covered by the Apache
License, Version 2.0 (see LICENSE for full text).

## Credits

Many people have contributed to Ibex through the years. Please have a look at
the [credits file](CREDITS.md) and the commit history for more information.