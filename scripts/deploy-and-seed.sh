#!/usr/bin/env bash
# DigitalOcean droplet redeploy: pull latest dev, rebuild all containers,
# wipe the stack for a fresh sequence, and reseed (see docs/README_feasibility.md
# "Redeploy" and "Seeding demo data" sections).
#
# Run this from the repo root on the droplet.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

git pull origin dev

# seed-demo-data.sh hardcodes document ids that only line up on a fresh
# sequence, so wipe any existing stack before rebuilding.
docker compose down -v
docker compose up -d --build

# Replicator startup-ordering flake (see docs/README_feasibility.md "Running
# the stack"): give the stack a moment before hitting the API.
echo "Waiting for the stack to come up..."
sleep 15
docker compose restart replicator

./scripts/seed-all.sh

echo "Deploy and seed complete."
