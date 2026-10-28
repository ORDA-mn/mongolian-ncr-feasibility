#!/usr/bin/env bash
# Server redeploy: pull the latest ${BRANCH:-main}, rebuild all containers,
# wipe the stack for a fresh sequence, and reseed (see docs/README_feasibility.md
# "Redeploy" and "Seeding demo data" sections).
#
# Run this from the repo root on the server. Set BRANCH to deploy a branch
# other than main, e.g. `BRANCH=dev ./scripts/deploy-and-seed.sh`.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

git pull origin "${BRANCH:-main}"

# The seed scripts register organisations, and registration rejects
# duplicate tax IDs and admin emails, so wipe any existing stack first.
docker compose down -v
# The database is empty after `down -v`, so this first boot has to build the
# schema (see DB_SYNCHRONIZE in docker-compose.yml).
DB_SYNCHRONIZE=true docker compose up -d --build

# Replicator startup-ordering flake (see docs/README_feasibility.md "Running
# the stack"): give the stack a moment before hitting the API.
echo "Waiting for the stack to come up..."
sleep 15
docker compose restart replicator

./scripts/seed-all.sh

echo "Deploy and seed complete."
