#!/usr/bin/env bash
# DigitalOcean droplet redeploy: pull latest dev and rebuild all containers,
# WITHOUT wiping existing data (see docs/README_feasibility.md "Redeploy").
#
# Use this for routine code-only updates. For a fresh reseed (wipes all
# data), use scripts/deploy-and-seed.sh instead.
#
# Run this from the repo root on the droplet.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

git pull origin dev

docker compose up -d --build

echo "Deploy complete."
