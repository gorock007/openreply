#!/usr/bin/env bash
# Sets up the OpenReply worker on a fresh Debian 12 / Ubuntu 24.04 VM
# (sized for a Google Cloud e2-micro). Safe to run again.
#
#   setup-worker.sh [REPO_URL]    install, or repair an install
#   setup-worker.sh --update      pull, reinstall, restart
#
# Run as a user with sudo. See docs/self-host-free.md.
set -euo pipefail

REPO_URL_DEFAULT="https://github.com/gorock007/openreply.git"
APP_DIR="/opt/openreply"
APP_USER="openreply"
APP_HOME="/var/lib/openreply"
ENV_DIR="/etc/openreply"
ENV_FILE="$ENV_DIR/worker.env"
SERVICE="openreply-worker"
UNIT_FILE="/etc/systemd/system/$SERVICE.service"
SWAPFILE="/swapfile"
NODE_MAJOR="24"

# Must be set and non-empty in the env file before the worker starts.
REQUIRED_VARS=(
  DATABASE_URL
  REDIS_URL
  ENCRYPTION_KEY
  NEXTAUTH_URL
  NEXTAUTH_SECRET
  META_GRAPH_API_VERSION
  INSTAGRAM_APP_ID
  INSTAGRAM_APP_SECRET
  FACEBOOK_APP_SECRET
)

log() { printf '==> %s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

if [[ $EUID -eq 0 ]]; then SUDO=(); else SUDO=(sudo); fi
as_root() { "${SUDO[@]}" "$@"; }
as_app() { sudo -u "$APP_USER" -H "$@"; }

usage() {
  sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//'
}

ensure_swap() {
  if [[ -n "$(swapon --show --noheadings 2>/dev/null)" ]]; then
    log "Swap already on"
    return
  fi
  log "Creating a 2 GB swapfile (npm ci needs more than 1 GB RAM)"
  if [[ ! -f $SWAPFILE ]]; then
    as_root fallocate -l 2G "$SWAPFILE" || as_root dd if=/dev/zero of="$SWAPFILE" bs=1M count=2048
    as_root chmod 600 "$SWAPFILE"
    as_root mkswap "$SWAPFILE" >/dev/null
  fi
  as_root swapon "$SWAPFILE"
  if ! grep -q "^$SWAPFILE " /etc/fstab; then
    echo "$SWAPFILE none swap sw 0 0" | as_root tee -a /etc/fstab >/dev/null
  fi
}

ensure_packages() {
  local current=""
  if command -v node >/dev/null; then
    current="$(node -v | sed 's/^v//; s/\..*//')"
  fi
  if [[ $current == "$NODE_MAJOR" ]] && command -v git >/dev/null; then
    log "Node.js $(node -v) and git already installed"
    return
  fi
  log "Installing Node.js $NODE_MAJOR and git"
  as_root apt-get update -qq
  as_root apt-get install -y -qq ca-certificates curl git >/dev/null
  if [[ $current != "$NODE_MAJOR" ]]; then
    curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | as_root bash - >/dev/null
    as_root apt-get install -y -qq nodejs >/dev/null
  fi
  log "Node.js $(node -v), npm $(npm -v)"
}

ensure_user() {
  if id "$APP_USER" >/dev/null 2>&1; then
    return
  fi
  log "Creating system user $APP_USER"
  as_root useradd --system --home-dir "$APP_HOME" --create-home --shell /usr/sbin/nologin "$APP_USER"
}

sync_repo() {
  local repo_url="$1"
  if [[ -d $APP_DIR/.git ]]; then
    log "Pulling latest code into $APP_DIR"
    as_app git -C "$APP_DIR" pull --ff-only
  else
    log "Cloning $repo_url into $APP_DIR"
    as_root install -d -o "$APP_USER" -g "$APP_USER" "$APP_DIR"
    as_app git clone "$repo_url" "$APP_DIR"
  fi
}

install_deps() {
  # The worker only needs the generated Prisma client, not `npm run build`:
  # see docs/setup.md, Step 1, point 5.
  log "Installing dependencies (npm ci, a few minutes on an e2-micro)"
  as_app bash -c "cd '$APP_DIR' && npm ci --no-audit --no-fund"
  log "Generating the Prisma client"
  as_app bash -c "cd '$APP_DIR' && npm run db:generate"
}

write_env_template() {
  as_root install -d -m 750 -o root -g "$APP_USER" "$ENV_DIR"
  {
    echo "# OpenReply worker environment. Values must match Vercel where noted"
    echo "# in docs/self-host-free.md (ENCRYPTION_KEY above all)."
    for name in "${REQUIRED_VARS[@]}"; do
      echo "$name="
    done
    echo
    echo "# Optional"
    echo "# COMMENT_DM_MAX_PER_HOUR="
    echo "# COMMENT_POLL_INTERVAL_MS="
    echo "# COMMENT_POLL_MAX_PER_SWEEP="
    echo "# COMMENT_POLL_LOOKBACK_HOURS="
  } | as_root tee "$ENV_FILE" >/dev/null
  as_root chown "root:$APP_USER" "$ENV_FILE"
  as_root chmod 600 "$ENV_FILE"
}

check_env() {
  if ! as_root test -f "$ENV_FILE"; then
    write_env_template
    log "Wrote a template to $ENV_FILE"
  fi
  as_root chown "root:$APP_USER" "$ENV_FILE"
  as_root chmod 600 "$ENV_FILE"

  # Only names are compared; values are never printed.
  local missing=() name
  for name in "${REQUIRED_VARS[@]}"; do
    if ! as_root grep -qE "^${name}=.+" "$ENV_FILE"; then
      missing+=("$name")
    fi
  done
  if ((${#missing[@]})); then
    printf '\nFill these in %s, then run this script again:\n' "$ENV_FILE" >&2
    printf '  %s\n' "${missing[@]}" >&2
    printf '\nEdit it with: sudo nano %s\n' "$ENV_FILE" >&2
    exit 1
  fi
  log "Env file has every required variable"
}

write_unit() {
  log "Writing $UNIT_FILE"
  as_root tee "$UNIT_FILE" >/dev/null <<EOF
[Unit]
Description=OpenReply worker
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=$APP_USER
WorkingDirectory=$APP_DIR
EnvironmentFile=$ENV_FILE
ExecStart=/usr/bin/npm run worker
Restart=always
RestartSec=5
MemoryMax=700M

[Install]
WantedBy=multi-user.target
EOF
  as_root systemctl daemon-reload
  as_root systemctl enable "$SERVICE" >/dev/null 2>&1
}

restart_service() {
  log "Restarting $SERVICE"
  as_root systemctl restart "$SERVICE"
  sleep 3
  if as_root systemctl is-active --quiet "$SERVICE"; then
    log "$SERVICE is running. Logs: sudo journalctl -u $SERVICE -f"
  else
    as_root journalctl -u "$SERVICE" -n 30 --no-pager >&2 || true
    die "$SERVICE did not stay up; see the log above"
  fi
}

main() {
  local update=0 repo_url="$REPO_URL_DEFAULT"
  case "${1:-}" in
    -h | --help) usage; exit 0 ;;
    --update) update=1 ;;
    "") ;;
    -*) usage >&2; exit 2 ;;
    *) repo_url="$1" ;;
  esac

  if ((update)); then
    [[ -d $APP_DIR/.git ]] || die "$APP_DIR is not set up yet; run without --update first"
    sync_repo "$repo_url"
    install_deps
    check_env
    restart_service
    return
  fi

  ensure_swap
  ensure_packages
  ensure_user
  sync_repo "$repo_url"
  install_deps
  check_env
  write_unit
  restart_service
}

main "$@"
