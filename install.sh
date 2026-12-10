#!/bin/bash
set -euo pipefail

PKG_DIR="$(cd "$(dirname "$0")" && pwd)"
PAYLOAD="$PKG_DIR/runtime.tar.gz"
TARGET="/root/gta2-maixcam2"
GAME_SERVICE="maixcam2-gta2-game.service"
WEB_SERVICE="maixcam2-gta2-web.service"
LEGACY_GAME_SERVICE="gta2-game.service"
LEGACY_WEB_SERVICE="gta2-web.service"

if [ "$(id -u)" -ne 0 ]; then
    echo "请以 root 用户在 MaixCAM2 上运行本安装脚本。"
    exit 1
fi

if [ ! -f "$PAYLOAD" ]; then
    echo "安装包不完整，缺少 runtime.tar.gz。"
    exit 1
fi

if ! tar -tzf "$PAYLOAD" >/dev/null 2>&1; then
    echo "runtime.tar.gz 校验失败。"
    exit 1
fi

echo "正在停止现有游戏服务..."
systemctl stop "$WEB_SERVICE" 2>/dev/null || true
systemctl stop "$GAME_SERVICE" 2>/dev/null || true
systemctl stop "$LEGACY_WEB_SERVICE" 2>/dev/null || true
systemctl stop "$LEGACY_GAME_SERVICE" 2>/dev/null || true

echo "正在安装到 $TARGET ..."
mkdir -p "$TARGET"
tar --warning=no-timestamp -xzf "$PAYLOAD" -C "$TARGET"
chmod +x "$TARGET/run_game.sh" "$TARGET/game/gta2.aarch64" "$TARGET/gta2-menu.sh"

cat > "/etc/systemd/system/$GAME_SERVICE" <<'UNIT'
[Unit]
Description=GTA 2 ARM64 game runtime for MaixCAM2
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/root/gta2-maixcam2/run_game.sh
WorkingDirectory=/root/gta2-maixcam2/game
Restart=no
TimeoutStopSec=10
KillSignal=SIGTERM

[Install]
WantedBy=multi-user.target
UNIT

cat > "/etc/systemd/system/$WEB_SERVICE" <<'UNIT'
[Unit]
Description=GTA 2 web viewer and controller for MaixCAM2
After=network-online.target maixcam2-gta2-game.service
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/bin/python3 /root/gta2-maixcam2/web_control.py
WorkingDirectory=/root/gta2-maixcam2
Restart=no
TimeoutStopSec=5
KillSignal=SIGTERM

[Install]
WantedBy=multi-user.target
UNIT

if [ -e "$TARGET/start-menu.sh" ]; then
    unlink "$TARGET/start-menu.sh"
fi
if [ -e /usr/local/bin/gta2 ]; then
    unlink /usr/local/bin/gta2
fi

systemctl daemon-reload
systemctl disable "$GAME_SERVICE" "$WEB_SERVICE" >/dev/null 2>&1 || true

echo
echo "安装完成，未设置开机启动，也未自动运行游戏。"
echo "日常启动菜单：$TARGET/gta2-menu.sh"
echo "运行命令：$TARGET/gta2-menu.sh"
