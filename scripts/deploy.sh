#!/usr/bin/env bash
# Server redeploy: pull the latest ${BRANCH:-main} and rebuild all containers,
# WITHOUT wiping existing data (see docs/README_feasibility.md "Redeploy").
#
# Use this for routine code-only updates. For a fresh reseed (wipes all
# data), use scripts/deploy-and-seed.sh instead.
#
# Run this from the repo root on the server. Set BRANCH to deploy a branch
# other than main, e.g. `BRANCH=dev ./scripts/deploy.sh`.
#
# On a brand-new server (empty database volume) run the first deploy as
# `DB_SYNCHRONIZE=true ./scripts/deploy.sh` so the schema gets built, or use
# scripts/deploy-and-seed.sh, which does that for you.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

git pull origin "${BRANCH:-main}"

docker compose up -d --build

echo "Deploy complete."
