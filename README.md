# kirin9000c-linux-audio

面向**所有 Linux 发行版**（Fedora、Debian、Ubuntu、Arch Linux ARM、openSUSE 等）的 **华为麒麟 9000C（`analog-less-machine-card` / `asp-codec-codecless` / `hwcxext_codec`）原生音频路由配置包**（MIT License，纯文本配置，零闭源二进制）。

同时原生支持 **PipeWire（`alsa-card-profile` / ACP）** 与 **PulseAudio**。

> **麒麟 9000C 开源 Linux 配套生态**：
> - GPU 原生 Wayland / GLVND / Mesa GBM / Flatpak 硬件加速：[maleoon910-wayland-compat](https://github.com/charlotte-linux/maleoon910-wayland-compat)
> - Fedora TuneD CPU 调频方案（面向保留 `tuned` / 笔记本电源模式切换的用户；**台式机 Fedora 用户建议直接停用或卸载 `tuned` / `tuned-ppd`**，使用原厂内核默认满频与 `cpuidle`）：[kirin9000c-fedora-tuning](https://github.com/meanlint/kirin9000c-fedora-tuning)

---

## 解决什么问题？

在麒麟 9000C（如华为擎云 W515x / W585x 等）原厂 5.10 内核上运行第三方 Linux 发行版时，经常会遇到两个典型故障：

1. **所有有声视频（Haruna / mpv / 浏览器视频）卡死在第一帧（如 `0.133s`）无法播放**，静音（`mpv --ao=null`）却能正常播；
2. **前置/后置 3.5mm 耳机、内置扬声器、HDMI / DisplayPort 音频与麦克风无声或无法热插拔切换**。

### 底层原因

华为麒麟 9000C 声卡（`analog-less-machine-card`）由 `asp-codec-codecless` 与外置编解码器 `hwcxext_codec` 组成，其底层接口路由开关默认关闭：
- `AUDIO_INTF2_SWITCH Switch`（模拟输出/输入 `hw:0,0` 所需的 ASP 时钟与 I2S2 接口路由）
- `AUDIO_INTF3_SWITCH Switch`（HDMI 音频 `hw:0,3`）
- `DP_AUDIO_SWITCH Switch`（DisplayPort 音频 `hw:0,4`）

上游 PipeWire / PulseAudio 没有内置华为这块声卡的 profile 映射，打开 `hw:0,0` 时不会开启 `AUDIO_INTF2_SWITCH` 与输出开关，导致音频 DMA 硬件指针 `hw_ptr` 停在 `0`、`asp_dma_irq` 中断恒为 `0`，最终把播放器音画同步时钟彻底锁死。

### 为什么用原生 ALSA Card Profile（而不是开机 `amixer` 脚本）？

- **零 hack 脚本、天然兼容重启与休眠唤醒**：完全由 `udev` + PipeWire（`ACP_PROFILE_SET`）/ PulseAudio（`PULSE_PROFILE_SET`）+ 内核 Jack 事件驱动；
- **完整热插拔与通路互斥**：插拔前置耳机、后置 3.5mm 音箱/耳机、HDMI、前置耳麦、后置麦克风、Line-In 全部自动切换并互斥关闭未用通路，防止串音；
- **未插耳机时也不卡视频**：内置 `Speaker` 回落通路会自动维持 `AUDIO_INTF2_SWITCH` 开启，即便 3.5mm 全部空置，ASP DMA 仍正常推进，视频照常流畅播放；
- **桌面音量面板原生识别**：KDE / GNOME 声音设置直接列出清晰的端口名称与图标。

---

## 支持的声卡与音频通路

- **匹配驱动（`91-kirin9000c-audio.rules`）**：`analog-less-machine`、`analog-less-machine-card`、`hwcxext_sound`、`hwcxextcard`
- **输出通路（Playback）**：
  - 前置 3.5mm 耳机（`Headphone Jack` → `AUDIO_INTF2_SWITCH` + `Headset`）
  - 后置 3.5mm 线路输出 / 耳机（`Rear HeadPhone Jack` → `AUDIO_INTF2_SWITCH` + `Rear Headphone`）
  - 扬声器 / 无耳机回落（`AUDIO_INTF2_SWITCH` + `Speaker`，插上前置/后置耳机时自动让位）
  - HDMI 音频（`hw:%f,3` + `HDMI Jack` → `AUDIO_INTF3_SWITCH`）
  - DisplayPort 音频（`hw:%f,4` → `DP_AUDIO_SWITCH`）
- **输入通路（Capture）**：
  - 前置 3.5mm 耳麦（`Headset Mic Jack` → `AUDIO_INTF2_SWITCH` + `Headset Mic`）
  - 后置 3.5mm 麦克风（`Rear Mic Jack` → `AUDIO_INTF2_SWITCH` + `Rear Mic`）
  - 后置线路输入（`LineIn Jack` → `AUDIO_INTF2_SWITCH` + `LineIn`）
  - 内置麦克风（`AUDIO_INTF2_SWITCH` + `Internal Mic`，插入外接麦时自动让位）

---

## 快速安装

所有通用预打包产物均发布在 [GitHub Releases](https://github.com/charlotte-linux/kirin9000c-linux-audio/releases/latest)（附 `SHA256SUMS`）：

### 方式一：Fedora / openSUSE / RHEL 系（通用 `noarch` RPM，推荐）

```bash
sudo dnf install --nogpgcheck \
  https://github.com/charlotte-linux/kirin9000c-linux-audio/releases/download/v1.0.0/kirin9000c-linux-audio-1.0.0-1.noarch.rpm
```

### 方式二：Debian / Ubuntu / Armbian / Deepin 系（通用 `_all.deb`，推荐）

```bash
curl -LO https://github.com/charlotte-linux/kirin9000c-linux-audio/releases/download/v1.0.0/kirin9000c-linux-audio_1.0.0-1_all.deb
sudo apt install ./kirin9000c-linux-audio_1.0.0-1_all.deb
```

### 方式三：Arch Linux ARM / Gentoo / 任意发行版（通用脚本安装）

```bash
git clone https://github.com/charlotte-linux/kirin9000c-linux-audio.git
cd kirin9000c-linux-audio
sudo ./scripts/install.sh
```
- 跨分区安装（例如从原厂麒麟挂载目标系统到 `/mnt`）：
  ```bash
  sudo ./scripts/install.sh --target /mnt
  ```

安装后重启系统，或在当前用户会话中重启音频服务即可立即生效：
```bash
# PipeWire 发行版（Fedora / Arch / Ubuntu 22.10+ / Debian 12+）
systemctl --user restart pipewire pipewire-pulse wireplumber

# PulseAudio 发行版
systemctl --user restart pulseaudio
```

---

## 验证与卸载

运行内置只读自检命令：
```bash
kirin9000c-audio-verify
```

卸载：
- RPM：`sudo dnf remove kirin9000c-linux-audio`
- DEB：`sudo apt remove kirin9000c-linux-audio`
- 脚本：`sudo ./scripts/uninstall.sh`

---

## License

[MIT License](LICENSE)
