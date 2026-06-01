# all-automation

个人默认代码与自动化脚本仓库（GitHub: `tanfulin92/all-automation`）。

## 定时同步系统时间（Rocky Linux 9.2）

依赖：`chrony`（脚本会自动 `dnf install`）

### 1. 上传到服务器后，立即校时一次

```bash
cd /path/to/all-automation
chmod +x scripts/*.sh
sudo ./scripts/sync-system-time.sh
```

### 2. 安装「每天自动执行」（推荐 systemd）

```bash
sudo ./scripts/install-sync-time-schedule.sh
```

默认 **每天 03:00** 执行。修改时间：

```bash
sudo systemctl edit all-automation-sync-time.timer
# 或编辑 /etc/systemd/system/all-automation-sync-time.timer 中的 OnCalendar
sudo systemctl daemon-reload
sudo systemctl restart all-automation-sync-time.timer
```

查看计划与日志：

```bash
systemctl list-timers all-automation-sync-time.timer
tail -f /var/log/all-automation/sync-system-time.log
```

### 3. 备选：使用 cron（不用 systemd timer 时）

```bash
sudo install -m 755 scripts/sync-system-time.sh /usr/local/bin/all-automation-sync-system-time
sudo cp cron.d/all-automation-sync-time /etc/cron.d/
sudo chmod 644 /etc/cron.d/all-automation-sync-time
sudo systemctl enable --now crond
```

日志：`/var/log/all-automation/sync-system-time.log`
