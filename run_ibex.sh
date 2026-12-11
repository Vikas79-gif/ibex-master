#!/bin/bash
# ============================================================================
# Ibex RISC-V CPU Simulation Runner (Windows + Docker)
# ============================================================================
# This script builds and runs the Ibex Simple System simulator in a Docker
# container. The Linux toolchain (RISC-V GCC, Verilator, Fusesoc v2.4.3) is
# installed in the container; tools are cached in C:\ibex-tools for reuse.
#
# Usage:
#   ./run_ibex.sh [program] [config]
#
# Examples:
#   ./run_ibex.sh                    # hello_test, "small" config (defaults)
#   ./run_ibex.sh hello_test maxperf
#   ./run_ibex.sh hello_test maxperf-pmp-bmfull
#   ./run_ibex.sh csr_test micro
#
# Prerequisites:
#   - Docker Desktop running (check with: docker ps)
#   - Git for Windows
#   - WSL2 backend enabled for Docker
# ============================================================================

set -e
cd "$(dirname "$0")"

# Configuration
TEST="${1:-hello_test}"   # Program to run: hello_test, csr_test, etc.
CONFIG="${2:-small}"      # Ibex config: small | micro | maxperf | maxperf-pmp-bmfull

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo "
${BLUE}╔══════════════════════════════════════════════════════════════════╗
║     Ibex RISC-V CPU Simulation Runner                              ║
╚══════════════════════════════════════════════════════════════════╝
${NC}
Program:    $TEST
Config:     $CONFIG
Docker:     ubuntu:22.04 (with toolchain cache)

Checking Docker availability...
"

if ! docker info >/dev/null 2>&1; then
    echo -e "${RED}ERROR: Docker daemon not reachable.${NC}"
    echo "Please start Docker Desktop and wait for the whale icon to become solid."
    exit 1
fi

echo -e "${GREEN}Docker is available.${NC}"
echo ""

docker run --rm \
  -v "//c/ibex-master:/ibex" \
  -v "//c/ibex-tools:/tools" \
  -w //ibex \
  ubuntu:22.04 \
  bash -c "
# ========================================================================
# Container: Ubuntu 22.04 with Ibex toolchain
# ========================================================================
set -e

echo '========================================'
echo 'Container: Installing system packages'
echo '========================================'
apt-get update -qq
apt-get install -y -qq make python3 python3-pip srecord wget libelf-dev zlib1g-dev >/dev/null 2>&1

echo '========================================'
echo 'Container: Installing Python packages'
echo '========================================'
pip3 install --quiet fusesoc==2.4.3 packaging

echo '========================================'
echo 'Container: Building hello_test binary'
echo '========================================'
make -C examples/sw/simple_system/$TEST

echo '========================================'
echo 'Container: Getting Fusesoc options'
echo '========================================'
FUSESOC_OPTS=\$(./util/ibex_config.py $CONFIG fusesoc_opts)
echo \"Options: \$FUSESOC_OPTS\"

echo '========================================'
echo 'Container: Building Sim with Fusesoc'
echo '========================================'
fusesoc --cores-root=. run --target=sim --setup --build lowrisc:ibex:ibex_simple_system \$FUSESOC_OPTS

echo '========================================'
echo 'Container: Running Simulation'
echo '========================================'
build/lowrisc_ibex_ibex_simple_system_0/sim-verilator/Vibex_simple_system \
  --raminit=examples/sw/simple_system/$TEST/$TEST.vmem

echo '========================================'
echo 'SUCCESS: All steps completed!'
echo '========================================'
"