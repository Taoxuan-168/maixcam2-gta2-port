# GTA 2 运行环境 for MaixCAM2

<p align="center">
  <img src="images/gta2-gameplay.png" alt="GTA 2 running on MaixCAM2" width="49%">
  <img src="images/gta2-menu.png" alt="GTA 2 main menu" width="49%">
</p>

这是一个已经完成 MaixCAM2 实机验证的 GTA 2 运行包。

游戏使用社区反编译的 `gta2_re` 代码，以原生 AArch64 程序运行。图形通过 Mesa llvmpipe 的 OpenGL ES 后端渲染，画面再由网页服务传给电脑浏览器，键盘输入会回传到设备上的游戏进程。

当前版本不会设置开机自启动，也不会在安装后自动运行游戏。

## 安装包内容

```text
maixcam2-gta2-port/
├── README.md
├── images/
│   ├── gta2-gameplay.png
│   └── gta2-menu.png
├── install.sh
└── runtime.tar.gz
```

- `install.sh` 是唯一安装脚本。
- `runtime.tar.gz` 包含游戏、ARM64 二进制、SDL2、Mesa、网页控制器和设备屏幕镜像程序。

## 系统要求

- MaixCAM2，AArch64 Linux
- Ubuntu 22.04 或兼容系统
- root 权限
- 至少约 300 MB 可用空间
- 电脑与 MaixCAM2 的 USB 网络可互通

## 首次安装

1. 把整个 `maixcam2-gta2-port` 文件夹复制到 MaixCAM2。

```bash
scp -r maixcam2-gta2-port root@10.92.148.1:/root/
```

2. 登录 MaixCAM2 并运行安装脚本。

```bash
ssh root@10.92.148.1
cd /root/maixcam2-gta2-port
chmod +x install.sh
./install.sh
```

安装脚本会完成以下操作：

- 停止旧版游戏和网页服务
- 将运行文件解压到 `/root/gta2-maixcam2`
- 创建 `/root/gta2-maixcam2/gta2-menu.sh`
- 注册 `maixcam2-gta2-game.service`
- 注册 `maixcam2-gta2-web.service`
- 禁用两个服务的开机自启动
- 不启动游戏，不启动网页服务

安装完成后，日常只需要使用游戏目录中的菜单脚本：

```text
/root/gta2-maixcam2/gta2-menu.sh
```

## 启动和关闭

在 MaixCAM2 终端运行：

```bash
/root/gta2-maixcam2/gta2-menu.sh
```

菜单包含：

```text
1. 启动
2. 关闭
0. 退出
```

选择 `1` 后会启动游戏和网页服务。电脑浏览器打开：

```text
http://10.92.148.1:8088/
```

如果 USB 网络地址发生变化，请在 MaixCAM2 的“设置 -> 设备信息”中查看新地址，并替换上面的 IP。

选择 `2` 后，网页服务和游戏服务都会关闭。

## 网页控制

点击网页中的游戏画面后，使用电脑键盘控制。

| 按键 | 游戏动作 |
|---|---|
| 方向键 / WASD | 移动、车辆控制和菜单选择 |
| Enter | 确认、上车或下车 |
| Esc | 暂停或返回 |
| Space | 手刹或动作键 |
| Ctrl | 攻击 |
| Shift | 步行或奔跑切换 |

网页右上角的“设备屏幕显示”用于控制 MaixCAM2 本机画面。

- 勾选后，MaixCAM2 屏幕显示当前游戏画面。
- 取消勾选后，MaixCAM2 屏幕会清为黑色。
- 该选项默认关闭。
- 同时开启设备屏幕和网页显示会降低帧率。

## 手动服务操作

通常不需要直接操作系统服务。排查问题时可以使用：

```bash
systemctl start maixcam2-gta2-game.service
systemctl start maixcam2-gta2-web.service
```

关闭：

```bash
systemctl stop maixcam2-gta2-web.service
systemctl stop maixcam2-gta2-game.service
```

查看状态：

```bash
systemctl status maixcam2-gta2-game.service
systemctl status maixcam2-gta2-web.service
```

查看日志：

```bash
journalctl -u maixcam2-gta2-game.service -f
journalctl -u maixcam2-gta2-web.service -f
```

## 运行目录

安装后的目录结构：

```text
/root/gta2-maixcam2/
├── game/
├── rootfs/
├── sdl-install/
├── clear_device_display.py
├── device_display.py
├── gta2-menu.sh
├── gta2_present_shim.so
├── run_game.sh
└── web_control.py
```

`gta2-menu.sh` 是唯一的日常启动入口。

## 技术结构

1. `gta2.aarch64` 以 SDL2 offscreen 模式运行。
2. Mesa llvmpipe 提供软件 OpenGL ES。
3. `gta2_present_shim.so` 从游戏的 OpenGL 帧缓冲读取画面。
4. 画面缩放到 240×180，并写入 `/dev/shm/gta2_frame`。
5. `web_control.py` 通过 WebSocket 将原始 RGB 帧发送到浏览器。
6. 浏览器将键盘事件回传为控制掩码。
7. `gta2_present_shim.so` 将控制掩码转换为 SDL 键盘事件。

## 已知限制

- 软件渲染时，游戏场景通常约为 9–18 FPS，菜单画面可接近 30 FPS。
- 网页预览固定为 240×180，以减少 USB 网络和 CPU 压力。
- 音频当前使用 dummy 驱动，设备端和网页端均无声。
- 同时开启网页与设备屏幕会降低整体帧率。
- 运行环境包含 GTA 2 数据，仅供设备持有人本地使用。

Grand Theft Auto 2 及相关素材的权利归 Rockstar Games 和 Take-Two Interactive 所有。本项目不是 Rockstar Games 或 Take-Two Interactive 的官方项目，也未获得其背书。
