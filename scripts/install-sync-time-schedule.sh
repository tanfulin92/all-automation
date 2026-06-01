#!/usr/bin/env bash
# Rocky Linux 9.x：安装 systemd 每日定时校时（推荐）
# 用法: sudo ./install-sync-time-schedule.sh          # 使用 systemd timer
#       sudo ./install-sync-time-schedule.sh --cron   # 改用 cron（会停用 timer）
set -euo pipefail

USE_CRON=false
[[ "${1:-}" == "--cron" ]] && USE_CRON=true

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SYNC_SCRIPT_SRC="${REPO_ROOT}/scripts/sync-system-time.sh"
SYNC_SCRIPT_DST="/usr/local/bin/all-automation-sync-system-time"
SERVICE_SRC="${REPO_ROOT}/systemd/all-automation-sync-time.service"
TIMER_SRC="${REPO_ROOT}/systemd/all-automation-sync-time.timer"
SERVICE_DST="/etc/systemd/system/all-automation-sync-time.service"
TIMER_DST="/etc/systemd/system/all-automation-sync-time.timer"
CRON_FILE="/etc/cron.d/all-automation-sync-time"

if [[ -f /etc/os-release ]]; then
  # shellcheck source=/dev/null
  source /etc/os-release
  if [[ "${ID}" != "rocky" && "${ID}" != "rhel" && "${ID}" != "almalinux" && "${ID}" != "centos" ]]; then
    echo "警告: 当前系统为 ${ID:-unknown}，脚本面向 Rocky/RHEL 9.x 设计。" >&2
  fi
fi

if [[ "${EUID}" -ne 0 ]]; then
  echo "请使用 root 运行: sudo $0" >&2
  exit 1
fi

install -m 755 "$SYNC_SCRIPT_SRC" "$SYNC_SCRIPT_DST"
install -m 644 "$SERVICE_SRC" "$SERVICE_DST"
install -m 644 "$TIMER_SRC" "$TIMER_DST"
mkdir -p /var/log/all-automation

systemctl daemon-reload
systemctl enable --now all-automation-sync-time.timer
systemctl start all-automation-sync-time.service || true

echo ""
echo "=== systemd 每日定时任务已安装 ==="
echo "脚本: ${SYNC_SCRIPT_DST}"
echo "计划: 每天 03:00（可在 ${TIMER_DST} 修改 OnCalendar）"
echo ""
echo "常用命令:"
echo "  查看下次执行时间: systemctl list-timers all-automation-sync-time.timer"
echo "  立即执行一次:     systemctl start all-automation-sync-time.service"
echo "  查看日志:         tail -f /var/log/all-automation/sync-system-time.log"
echo "  停用定时:         systemctl disable --now all-automation-sync-time.timer"
if [[ "$USE_CRON" == true ]]; then
  systemctl disable --now all-automation-sync-time.timer 2>/dev/null || true
  install -m 644 "${REPO_ROOT}/cron.d/all-automation-sync-time" "$CRON_FILE"
  systemctl enable --now crond
  echo ""
  echo "=== 已改用 cron：每天 03:00 ==="
  echo "配置文件: ${CRON_FILE}"
else
  echo ""
  echo "=== 可选：改用 cron ==="
  echo "  sudo $0 --cron"
fi
