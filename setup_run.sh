#!/bin/bash
# Ibex setup & run script (runs inside a Linux container)
# Usage: bash setup_run.sh
set -ex

cd /ibex

# ---- 1. Build dependencies ------------------------------------------------
apt-get update
apt-get install -y \
  make autoconf g++ flex bison libelf-dev wget xz-utils ca-certificates \
  python3 python3-pip python3-yaml device-tree-compiler srecord zlib1g-dev \
  git clang-format

# ---- 2. RISC-V toolchain (RV32IMCB, matching CI) ---------------------------
# NOTE: /tools is a bind-mounted host dir so installs persist between runs.
if [ ! -d /tools/riscv ]; then
  mkdir -p /tools/riscv && chmod 777 /tools/riscv
  wget -qO- 'https://github.com/lowRISC/lowrisc-toolchains/releases/download/20220210-1/lowrisc-toolchain-gcc-rv32imcb-20220210-1.tar.xz' \
    | tar -C /tools/riscv -xJ --strip-components=1
fi
export PATH=/tools/riscv/bin:$PATH
riscv32-unknown-elf-gcc --version | head -1

# ---- 3. Verilator v4.210 (matching CI) -------------------------------------
if [ ! -d /tools/verilator ]; then
  mkdir -p /tools/verilator && chmod 777 /tools/verilator
  wget -qO- 'https://storage.googleapis.com/verilator-builds/verilator-v4.210.tar.gz' \
    | tar -C /tools/verilator -xz
fi
export PATH=/tools/verilator/v4.210/bin:$PATH
verilator --version

# ---- 4. Fusesoc -------------------------------------------------------------
pip3 install --quiet fusesoc==2.4.3 packaging
fusesoc --version

# ---- 5. Build hello_test (RV32IMCB bare-metal binary + .vmem) ---------------
make -C examples/sw/simple_system/hello_test

# ---- 6. Build Simple System simulator with Verilator/Fusesoc ----------------
FUSESOC_OPTS=$(./util/ibex_config.py small fusesoc_opts)
fusesoc --cores-root=. run --target=sim --setup --build \
  lowrisc:ibex:ibex_simple_system $FUSESOC_OPTS

# ---- 7. Run the simulation ---------------------------------------------------
build/lowrisc_ibex_ibex_simple_system_0/sim-verilator/Vibex_simple_system \
  --raminit=examples/sw/simple_system/hello_test/hello_test.vmem

echo "=== ISEX SIMULATION SUCCEEDED ==="
