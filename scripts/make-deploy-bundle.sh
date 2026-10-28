#!/usr/bin/env bash
# Builds a single compressed file to scp onto a locked-down server (e.g. the NDC
# box) where the registry must come up with nothing but `docker compose up -d`.
#
# Two modes:
#
#   offline (default)  Self-contained. Runs the image builds HERE, `docker save`s
#                      them into the bundle, and ships a build-free compose file
#                      that only references those images. The server needs a
#                      Docker daemon and nothing else - no Docker Hub, no npm
#                      registry, no internet. Big (several hundred MB compressed).
#
#   source             Just the build context (no docs or reference material), for a
#                      server that CAN reach Docker Hub and the npm registry.
#                      Small (~20 MB) but `docker compose up -d --build` there
#                      pulls node/nginx/postgres and runs a full yarn install.
#
# Both modes include .env (gitignored, so it is added explicitly) plus the
# init.sql and users/organisations.csv files that docker-compose.yml bind-mounts.
# The .env is checked for the keys the stack refuses to start without, so a
# missing one fails here rather than on the server.
#
# The bundle's up.sh handles the first start: an empty database needs
# DB_SYNCHRONIZE=true to build its schema (see docker-compose.yml), and the
# backend should run with it off afterwards.
#
# Usage:
#   scripts/make-deploy-bundle.sh                        # offline bundle, localhost URLs
#   scripts/make-deploy-bundle.sh --host 10.0.0.5        # offline, reachable over the LAN
#   scripts/make-deploy-bundle.sh --mode source
#   scripts/make-deploy-bundle.sh --no-build             # reuse images already built here
#   scripts/make-deploy-bundle.sh --platform linux/arm64 # ARM server
#
# IMPORTANT (offline mode): saved images only run on the architecture they were
# built for. This defaults to linux/amd64 because servers are nearly always
# x86_64 while this is usually built on an Apple Silicon laptop - so the default
# is a cross-build under QEMU and takes appreciably longer than a native one.
# Check the server with `uname -m`: x86_64 means linux/amd64, aarch64 means
# linux/arm64. Getting it wrong surfaces only as an exec format error on the
# server, after the whole bundle has been copied across.
#
# IMPORTANT (offline mode): the web container is a static nginx bundle, so the
# backend URL is baked in AT BUILD TIME by Vite. If browsers will reach the
# server as anything other than http://localhost, you must pass --host with the
# address they will use, or the UI will call localhost:3000 and fail. Editing
# .env on the server cannot fix that after the fact.
set -euo pipefail

MODE=offline
HOST=""
OUT_DIR=""
DO_BUILD=1
TAG=bundle
PROJECT_NAME=ncr
# Servers are overwhelmingly x86_64, and this is usually built on an Apple
# Silicon laptop, so default to the target rather than to the build host.
# Cross-building runs under QEMU emulation and is slow but correct.
PLATFORM=linux/amd64

usage() { sed -n '2,40p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --mode) MODE="${2:?--mode needs offline|source}"; shift 2 ;;
    --mode=*) MODE="${1#*=}"; shift ;;
    --source) MODE=source; shift ;;
    --host) HOST="${2:?--host needs an address}"; shift 2 ;;
    --host=*) HOST="${1#*=}"; shift ;;
    --out) OUT_DIR="${2:?--out needs a directory}"; shift 2 ;;
    --out=*) OUT_DIR="${1#*=}"; shift ;;
    --no-build) DO_BUILD=0; shift ;;
    --tag) TAG="${2:?--tag needs a value}"; shift 2 ;;
    --project) PROJECT_NAME="${2:?--project needs a value}"; shift 2 ;;
    --platform) PLATFORM="${2:?--platform needs e.g. linux/amd64}"; shift 2 ;;
    --platform=*) PLATFORM="${1#*=}"; shift ;;
    -h|--help) usage 0 ;;
    *) echo "unknown option: $1" >&2; usage 1 >&2 ;;
  esac
done

case "$MODE" in
  offline|source) ;;
  *) echo "--mode must be offline or source (got: $MODE)" >&2; exit 1 ;;
esac

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

OUT_DIR="${OUT_DIR:-$REPO_ROOT/dist-deploy}"
STAMP="$(date +%Y%m%d-%H%M)"
BUNDLE_NAME="ncr-$MODE-$STAMP"
STAGE="$OUT_DIR/$BUNDLE_NAME"
TARBALL="$OUT_DIR/$BUNDLE_NAME.tar.gz"

SERVICES_IMAGE="ncr-services:$TAG"
WEB_IMAGE="ncr-web:$TAG"
DB_IMAGE="ncr-postgres:$TAG"

log() { printf '\n==> %s\n' "$*"; }
die() { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

[[ -f "$REPO_ROOT/.env" ]] || die ".env not found at $REPO_ROOT/.env - the stack will not boot without it. Create it first (see README.md)."
# docker-compose.yml and the backend refuse to start without these. Catch a
# missing one here, before a bundle is built and copied to a server that may
# have no way to fix it.
for key in DB_PASSWORD USER_JWT_SECRET REFRESH_TOKEN_JWT_SECRET ADMIN_JWT_SECRET; do
  grep -Eq "^${key}=.+" "$REPO_ROOT/.env" || die "$key is missing or empty in .env. The stack will not start without it."
done
command -v docker >/dev/null || die "docker not found on PATH."
command -v python3 >/dev/null || die "python3 not found on PATH (needed to rewrite the compose file)."

rm -rf "$STAGE"
mkdir -p "$STAGE"

# ---------------------------------------------------------------------------
# Files both modes need: the compose bind-mount targets and the env file.
# docker-compose.yml mounts these by relative path, so the layout must match.
# ---------------------------------------------------------------------------
stage_runtime_files() {
  cp "$REPO_ROOT/.env" "$STAGE/.env"
  # The bundle directory carries a timestamp, so without this the project name
  # (and with it the volume names) would change on every redeploy and strand the
  # previous database. Pin it in the copy only - never touch the repo's .env.
  if ! grep -q '^COMPOSE_PROJECT_NAME=' "$STAGE/.env"; then
    printf '\n# Pins container and volume names across redeploys. Do not change.\nCOMPOSE_PROJECT_NAME=%s\n' "$PROJECT_NAME" >> "$STAGE/.env"
  fi
  cp "$REPO_ROOT/init.sql" "$STAGE/init.sql"
  mkdir -p "$STAGE/backend/services"
  cp "$REPO_ROOT/backend/services/users.csv" "$STAGE/backend/services/users.csv"
  cp "$REPO_ROOT/backend/services/organisations.csv" "$STAGE/backend/services/organisations.csv"

  # Seeding is optional but the scripts are tiny and useless to leave behind.
  mkdir -p "$STAGE/scripts"
  cp "$REPO_ROOT"/scripts/seed-*.sh "$STAGE/scripts/" 2>/dev/null || true
  cp "$REPO_ROOT/scripts/backdate-jcm-dates.py" "$STAGE/scripts/" 2>/dev/null || true
  chmod +x "$STAGE"/scripts/*.sh 2>/dev/null || true
}

# up.sh: start the stack, building the schema on the first start. An empty
# database has no tables, and the backend only creates them when started with
# DB_SYNCHRONIZE=true. Sync should be off afterwards (configuration.ts explains
# why), so on a first start this boots with it on, waits for the backend to
# come up, then recreates the stack with it off. That second `up -d` also
# restarts any service that exited while the schema was still being built.
# $1 is the step that runs before starting (loading images, or nothing), and
# $2 the extra `docker compose up` flags.
write_up_sh() {
  cat > "$STAGE/up.sh" <<EOF
#!/usr/bin/env bash
# Starts the registry. Safe to re-run.
set -euo pipefail
cd "\$(dirname "\${BASH_SOURCE[0]}")"
$1
project="\$(sed -n 's/^COMPOSE_PROJECT_NAME=//p' .env | tail -1)"
if docker volume inspect "\${project}_data" >/dev/null 2>&1; then
  docker compose up -d $2
else
  echo "First start: empty database, so the backend will build the schema."
  DB_SYNCHRONIZE=true docker compose up -d $2
  started=0
  for _ in \$(seq 1 60); do
    if docker compose logs national 2>&1 | grep -q 'successfully started'; then
      started=1; break
    fi
    sleep 5
  done
  if [ "\$started" != 1 ]; then
    echo "The backend did not start within 5 minutes. See: docker compose logs national" >&2
    exit 1
  fi
  echo "Schema built. Restarting with schema sync off."
  docker compose up -d
fi
docker compose ps
EOF
  chmod +x "$STAGE/up.sh"
}

# Build-time URLs. These are consumed by docker-compose.yml's ${VAR:-default}
# args, so exporting them here is what bakes them into the web image.
if [[ -n "$HOST" ]]; then
  case "$HOST" in
    http://*|https://*) BASE="$HOST" ;;
    *) BASE="http://$HOST" ;;
  esac
  BASE="${BASE%/}"
  export VITE_APP_BACKEND="$BASE:3000"
  export VITE_APP_STAT_URL="$BASE:3100"
  export BACKEND_HOST="$BASE:3000"
  log "Baking host $BASE into the web image (backend $VITE_APP_BACKEND, stats $VITE_APP_STAT_URL)"
else
  log "No --host given: the UI will be built against http://localhost:3000. Fine only if the browser runs on the server itself."
fi

if [[ "$MODE" == offline ]]; then
  # -------------------------------------------------------------------------
  # 1. Build. `national` and the other three backend services share one image,
  #    so only `national` and `web` are built; the rest are retagged later.
  # -------------------------------------------------------------------------
  # Built under a dedicated project name so the intermediate image tags can
  # never collide with the ones the developer's own `docker compose up` uses.
  # That matters most when cross-building: an amd64 image landing on the tag a
  # local arm64 stack expects would break the next `up -d` here.
  export COMPOSE_PROJECT_NAME=ncrbuild
  BUILD_PROJECT=ncrbuild

  if [[ "$DO_BUILD" == 1 ]]; then
    log "Building images (national, web) for $PLATFORM"
    DOCKER_DEFAULT_PLATFORM="$PLATFORM" docker compose build national web
  else
    log "--no-build: reusing images already present"
  fi

  docker image inspect "${BUILD_PROJECT}-national" >/dev/null 2>&1 || die "image ${BUILD_PROJECT}-national not found. Drop --no-build so it gets built."
  docker image inspect "${BUILD_PROJECT}-web" >/dev/null 2>&1 || die "image ${BUILD_PROJECT}-web not found. Drop --no-build so it gets built."

  log "Tagging $SERVICES_IMAGE and $WEB_IMAGE"
  docker tag "${BUILD_PROJECT}-national" "$SERVICES_IMAGE"
  docker tag "${BUILD_PROJECT}-web" "$WEB_IMAGE"

  # -------------------------------------------------------------------------
  # 2. The db image comes straight from the registry, so it has to travel too.
  #    It is pulled by digest for the target platform and given a bundle-local
  #    tag. Pulling 'postgres' by name would repoint this machine's
  #    postgres:latest at the target architecture and break the local stack.
  # -------------------------------------------------------------------------
  DB_IMAGE_SRC="$(docker compose config --format json --no-interpolate | python3 -c 'import json,sys; print(json.load(sys.stdin)["services"]["db"]["image"])')"
  DB_REPO="${DB_IMAGE_SRC%%:*}"
  PLAT_OS="${PLATFORM%%/*}"
  PLAT_ARCH="${PLATFORM##*/}"

  log "Resolving $DB_IMAGE_SRC for $PLATFORM"
  DB_DIGEST="$(docker buildx imagetools inspect "$DB_IMAGE_SRC" --format \
    "{{ range .Manifest.Manifests }}{{ if and .Platform (eq .Platform.OS \"$PLAT_OS\") (eq .Platform.Architecture \"$PLAT_ARCH\") }}{{ .Digest }}{{ end }}{{ end }}" 2>/dev/null || true)"
  [[ -n "$DB_DIGEST" ]] || die "could not resolve a $PLATFORM manifest for $DB_IMAGE_SRC. This step needs registry access on THIS machine."

  docker pull --platform "$PLATFORM" "${DB_REPO}@${DB_DIGEST}" >/dev/null
  docker tag "${DB_REPO}@${DB_DIGEST}" "$DB_IMAGE"

  # -------------------------------------------------------------------------
  #    Every image must actually be the target architecture. Getting this wrong
  #    is invisible until `up -d` on the server dies with an exec format error,
  #    long after the bundle has been copied over a slow link.
  # -------------------------------------------------------------------------
  for img in "$SERVICES_IMAGE" "$WEB_IMAGE" "$DB_IMAGE"; do
    got="$(docker image inspect "$img" --format '{{.Os}}/{{.Architecture}}')"
    [[ "$got" == "$PLATFORM" ]] || die "$img is $got but the bundle targets $PLATFORM. Rebuild without --no-build."
  done
  log "Verified all three images are $PLATFORM"

  # -------------------------------------------------------------------------
  # 3. Compose file with every build: section removed and the saved image tags
  #    pinned in its place, so `up -d` can never try to build on the server.
  #    --no-interpolate keeps ${VAR} references intact so the shipped .env is
  #    still live for the backend containers.
  # -------------------------------------------------------------------------
  log "Generating build-free docker-compose.yml"
  python3 - "$REPO_ROOT" "$SERVICES_IMAGE" "$WEB_IMAGE" "$STAGE/docker-compose.yml" "$PROJECT_NAME" "$DB_IMAGE" <<'PY'
import json, os, subprocess, sys

repo_root, services_image, web_image, out_path, project_name, db_image = sys.argv[1:7]
spec = json.loads(subprocess.run(
    ["docker", "compose", "config", "--format", "json", "--no-interpolate"],
    cwd=repo_root, check=True, capture_output=True, text=True).stdout)

# Every backend service is the same image, differing only by RUN_MODULE.
# Pin the project name rather than letting it default to the extracted
# directory name. It prefixes the 'data' and 'filestore' volumes, so a wobbly
# name would silently orphan the database on the next re-extract.
spec["name"] = project_name

# `compose config` also bakes a resolved name into every volume and network,
# derived from the project name on THIS machine. Left in place they would
# override the project prefix on the server and produce volumes named after
# whatever directory the bundle happened to be built in. Drop them so compose
# derives the names from the project again. External resources are named on
# purpose, so leave those alone.
for section in ("volumes", "networks"):
    for entry in (spec.get(section) or {}).values():
        if isinstance(entry, dict) and not entry.get("external"):
            entry.pop("name", None)

image_for = {
    "db": db_image,
    "national": services_image,
    "stats": services_image,
    "replicator": services_image,
    "fake-external": services_image,
    "web": web_image,
}

for name, svc in spec["services"].items():
    svc.pop("build", None)
    if name in image_for:
        svc["image"] = image_for[name]
    elif not svc.get("image"):
        raise SystemExit(f"service {name!r} has neither a build nor an image - cannot bundle it")

    # `compose config` absolutises bind mount sources against this machine.
    # Rewrite them back to repo-relative so they resolve inside the bundle.
    for vol in svc.get("volumes", []):
        src = vol.get("source")
        if vol.get("type") == "bind" and src and os.path.isabs(src):
            rel = os.path.relpath(src, repo_root)
            if rel.startswith(".."):
                raise SystemExit(f"bind mount {src!r} lives outside the repo - cannot bundle it")
            vol["source"] = "./" + rel

# Written as JSON on purpose: YAML is a superset of JSON, so compose reads this
# happily, and it needs no third-party YAML library to emit.
with open(out_path, "w") as fh:
    json.dump(spec, fh, indent=2)
    fh.write("\n")
PY

  stage_runtime_files

  # -------------------------------------------------------------------------
  # 4. Save the images. One archive so shared layers are stored once.
  # -------------------------------------------------------------------------
  log "Saving images to the bundle (this is the slow part)"
  mkdir -p "$STAGE/images"
  # One archive, so the layers the three images share are stored once.
  docker save "$SERVICES_IMAGE" "$WEB_IMAGE" "$DB_IMAGE" -o "$STAGE/images/ncr-images.tar"

  cat > "$STAGE/load-images.sh" <<'EOF'
#!/usr/bin/env bash
# Loads the bundled images into the local Docker daemon. Run once, before the
# first `docker compose up -d`. Safe to re-run.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"
docker load -i images/ncr-images.tar
echo "Images loaded."
EOF
  chmod +x "$STAGE/load-images.sh"

  write_up_sh "./load-images.sh" ""

  cat > "$STAGE/DEPLOY.txt" <<EOF
Mongolia National Carbon Registry - offline deployment bundle
Built $(date -u '+%Y-%m-%d %H:%M UTC') from $(git rev-parse --short HEAD 2>/dev/null || echo 'unknown rev')
UI built against: ${VITE_APP_BACKEND:-http://localhost:3000}
Architecture:     $PLATFORM  <- must match the server, check with 'uname -m'
                  (x86_64 = linux/amd64, aarch64 = linux/arm64)

Requires: a running Docker daemon with the compose plugin. No internet needed.

  1. tar xzf $BUNDLE_NAME.tar.gz
  2. cd $BUNDLE_NAME
  3. ./up.sh

up.sh imports the bundled images, then starts the stack. On the first start
the database is empty: up.sh boots the backend with DB_SYNCHRONIZE=true so it
builds the schema, then restarts it with sync off. To do it by hand instead:
./load-images.sh, then 'DB_SYNCHRONIZE=true docker compose up -d' once, and
plain 'docker compose up -d' after that.

Then browse to http://<server>:3030
  API      :3000
  Analytics:3100
  Postgres :5432, on the server's localhost only

Optional demo data, once the API answers on :3000:
  ./scripts/seed-all.sh

Notes
  * This compose file has no build: sections. It only uses the images in
    images/ncr-images.tar, so it cannot reach out to a registry or npm.
  * .env holds the database password, the JWT secrets and the Mapbox token,
    copied from the machine that built this bundle. Replace them before this
    is treated as a production deployment. DB_PASSWORD is fixed when the
    database volume is first created, so change it before the first start.
  * The external registries (KHUR, DAN, CAD Trust and others) are simulated by
    the fake-external service. See docs/HANDOVER.md in the repository.
  * The web UI is a static build: its backend URL is fixed at build time. To
    point it somewhere else, rebuild the bundle with --host <address>.
  * On the first start, the first minute of logs shows 'Unable to connect to the database.
    Retrying' and a 'duplicate key ... pg_type_typname_nsp_index' error. That
    is expected: the services start before Postgres is accepting connections
    and retry. Wait for 'Nest application successfully started'.
  * Data lives in the named volumes 'data' (postgres) and 'filestore'
    (uploads). 'docker compose down' keeps them; 'down -v' destroys them.
EOF

else
  # -------------------------------------------------------------------------
  # source mode: ship the build context, minus everything the runtime does not
  # read. Uses git's tracked-file list as the base so stray local junk (.DS_Store,
  # editor swapfiles, node_modules, dist) can't ride along.
  # -------------------------------------------------------------------------
  log "Staging source tree (tracked files, minus docs and other non-runtime content)"
  python3 - "$STAGE" "$REPO_ROOT" <<'PY'
import os, shutil, subprocess, sys

stage, repo_root = sys.argv[1:3]
os.chdir(repo_root)

# Directories that hold documentation, notes and demo material only. None of it
# is read at runtime or during the image builds.
skip_dirs = (
    "docs/", "documention/", "context/", "demo/", "testing/",
    ".github/", ".vscode/", ".claude/",
)
# Root-level files that are project meta rather than build inputs.
skip_files = {
    "README.md", "CHANGES.md", "CODE_OF_CONDUCT.md", "COMMUNITY.md",
    "COMMUNITY_GUIDELINES.md", "CONTRIBUTING.md", "SECURITY.md",
    "TOR National Implementation.md",
    "Example Carbon Registry Workflows (3).png",
}

tracked = subprocess.run(["git", "ls-files", "-z"],
                         check=True, capture_output=True, text=True).stdout

kept = 0
for path in tracked.split("\0"):
    if not path:
        continue
    if path.startswith(skip_dirs) or path in skip_files:
        continue
    # Prebuilt output and dependency trees: the Dockerfiles regenerate these.
    if "/node_modules/" in path or "/dist/" in path or path.endswith(".DS_Store"):
        continue
    if path.endswith((".swp", ".swo")):  # editor swapfiles committed by accident
        continue
    if not os.path.exists(path):  # tracked but deleted locally
        continue
    dest = os.path.join(stage, path)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    shutil.copy2(path, dest)
    kept += 1

print(f"staged {kept} files")
PY

  stage_runtime_files

  # Builds the images on the server, so it needs registry and npm access.
  write_up_sh "" "--build"

  cat > "$STAGE/DEPLOY.txt" <<EOF
Mongolia National Carbon Registry - source deployment bundle
Built $(date -u '+%Y-%m-%d %H:%M UTC') from $(git rev-parse --short HEAD 2>/dev/null || echo 'unknown rev')

Requires: Docker with the compose plugin, AND outbound access to Docker Hub and
the npm registry. If the server is air-gapped, use the offline bundle instead
(scripts/make-deploy-bundle.sh with no --mode flag).

  1. tar xzf $BUNDLE_NAME.tar.gz
  2. cd $BUNDLE_NAME
  3. ./up.sh

The images are not prebuilt here, so the first start compiles the backend and
the Vite frontend. The first start also builds the database schema: up.sh
boots the backend with DB_SYNCHRONIZE=true, then restarts it with sync off.
Plain 'docker compose up -d' works on every later start.

Then browse to http://<server>:3030 (API :3000, analytics :3100).

Optional demo data, once the API answers on :3000:
  ./scripts/seed-all.sh

Note: the web UI bakes its backend URL in at build time. It defaults to
http://localhost:3000; set VITE_APP_BACKEND, VITE_APP_STAT_URL and BACKEND_HOST
in .env before building if browsers reach this server by another address.
EOF
fi

# ---------------------------------------------------------------------------
# Compress. gzip rather than zstd/xz: it is the one thing every locked-down box
# is guaranteed to be able to unpack.
# ---------------------------------------------------------------------------
log "Compressing $TARBALL"
tar -czf "$TARBALL" -C "$OUT_DIR" "$BUNDLE_NAME"
rm -rf "$STAGE"

SIZE="$(du -h "$TARBALL" | cut -f1)"
log "Done: $TARBALL ($SIZE)"
cat <<EOF

Copy and run:
  scp "$TARBALL" user@server:~/
  ssh user@server
  tar xzf $BUNDLE_NAME.tar.gz && cd $BUNDLE_NAME
  cat DEPLOY.txt
  ./up.sh
EOF
