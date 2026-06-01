#!/usr/bin/env bash
# Rocky Linux 9.x：使用 chrony 校准系统时间（需 root）
set -euo pipefail

LOG_DIR="/var/log/all-automation"
LOG_FILE="${LOG_DIR}/sync-system-time.log"
CHRONY_CONF="/etc/chrony.conf"
EXTRA_POOL="cn.pool.ntp.org"

mkdir -p "$LOG_DIR"

log() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" | tee -a "$LOG_FILE"
}

require_root() {
  if [[ "${EUID}" -ne 0 ]]; then
    exec sudo "$0" "$@"
  fi
}

ensure_chrony() {
  if ! command -v chronyc >/dev/null 2>&1; then
    log "安装 chrony..."
    dnf install -y chrony
  fi

  if ! grep -qF "server ${EXTRA_POOL}" "$CHRONY_CONF" 2>/dev/null; then
    log "在 ${CHRONY_CONF} 中添加 NTP 源: ${EXTRA_POOL}"
    cp -a "$CHRONY_CONF" "${CHRONY_CONF}.bak.$(date +%Y%m%d%H%M%S)"
    cat >>"$CHRONY_CONF" <<EOF

# all-automation: 额外 NTP 源
server ${EXTRA_POOL} iburst
EOF
  fi

  timedatectl set-ntp true 2>/dev/null || true
  systemctl enable chronyd
  systemctl restart chronyd
}

wait_for_sync() {
  local i
  for i in {1..30}; do
    if chronyc tracking 2>/dev/null | grep -qE 'Leap status\s*:\s*Normal'; then
      return 0
    fi
    if chronyc tracking 2>/dev/null | grep -q 'Reference ID'; then
      if ! chronyc tracking 2>/dev/null | grep -qE 'Reference ID\s*:\s*00000000'; then
        return 0
      fi
    fi
    sleep 1
  done
  return 1
}

force_step() {
  log "执行 chronyc makestep 强制校时..."
  chronyc -a makestep >>"$LOG_FILE" 2>&1 || true
}

show_status() {
  {
    echo "=== timedatectl ==="
    timedatectl status
    echo "=== chronyc tracking ==="
    chronyc tracking
    echo "=== chronyc sources ==="
    chronyc -n sources
  } >>"$LOG_FILE" 2>&1
}

main() {
  require_root "$@"
  ensure_chrony
  force_step

  if wait_for_sync; then
    log "时间同步成功"
    show_status
    exit 0
  fi

  log "警告: 未在 30 秒内确认同步状态，请检查 chronyd 与网络"
  show_status
  exit 1
}

main "$@"
