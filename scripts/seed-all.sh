#!/usr/bin/env bash
# Runs all three seed scripts in the order required by docs/README_feasibility.md:
#   1. seed-demo-data.sh      — base demo data, requires a freshly reseeded stack
#   2. seed-demo-data-jcm.sh  — additive real JCM project data
#   3. seed-phase-a-jcm.sh    — additive Phase A pre-seed for the time-constrained demo
#
# Run against a freshly reseeded stack (`docker compose down -v && docker compose up -d`)
# since seed-demo-data.sh hardcodes document ids that only line up on a fresh sequence.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

./seed-demo-data.sh
./seed-demo-data-jcm.sh
./seed-phase-a-jcm.sh
