# kirin9000c-linux-audio

适用于华为麒麟 9000C（`analog-less-machine-card` / `asp-codec-codecless` / `hwcxext_codec`）的原生 ALSA Card Profile 音频路由配置包，同时兼容 **PipeWire（ACP）** 与 **PulseAudio**。

> 纯文本配置（MIT 协议），不包含任何闭源二进制，适用于 Fedora、Debian、Ubuntu、Arch Linux ARM、openSUSE 等发行版。**本包仅针对原厂 5.10 内核；社区主线 6.18 内核（[linux-kirin9000c-lts](https://github.com/charlotte-linux/linux-kirin9000c-lts)）已采用标准 ALSA 双声卡方案，无需安装本包（双系统共存亦无冲突）。**

## 背景与原理

在原厂 5.10 内核上运行第三方 Linux 发行版时，麒麟 9000C 板载声卡通常会遇到两个问题：
1. 有声视频在浏览器或播放器（mpv / Haruna）中卡在第一帧无法前进，静音播放正常；
2. 前后 3.5mm 耳机、扬声器、HDMI / DP 音频与麦克风无声，或插拔后无法自动切换。

原因是该声卡的底层路由开关默认关闭（`AUDIO_INTF2_SWITCH` 控制模拟口 `hw:0,0`，`AUDIO_INTF3_SWITCH` 控制 HDMI `hw:0,3`，`DP_AUDIO_SWITCH` 控制 DP `hw:0,4`）。上游 PipeWire / PulseAudio 缺少对应 profile，打开设备时不会启用开关，导致音频 DMA 硬件指针 `hw_ptr` 停在 0、`asp_dma_irq` 不产生中断，最终锁死播放器的音画同步时钟。

本包通过 `udev`（`91-kirin9000c-audio.rules`）设置 `ACP_PROFILE_SET` 与 `PULSE_PROFILE_SET`，由 PipeWire / PulseAudio 按内核 Jack 事件原生管理开关与端口切换：
- 自动响应重启、休眠唤醒与 3.5mm / HDMI 插拔，各模拟输出互斥防串音；
- 未插入任何耳机时，内置 `Speaker` 回落通路维持 `AUDIO_INTF2_SWITCH` 开启，避免视频播放卡死；
- 桌面声音设置面板直接显示清晰的端口名称。

## 支持的声卡与通路

匹配平台驱动：`analog-less-machine`、`analog-less-machine-card`、`hwcxext_sound`、`hwcxextcard`。

| 方向 | 端口 | 对应开关 / 节点 |
| :--- | :--- | :--- |
| 输出 | 前置 3.5mm 耳机 | `Headphone Jack` → `AUDIO_INTF2_SWITCH` + `Headset` |
| 输出 | 后置 3.5mm 线路输出 / 耳机 | `Rear HeadPhone Jack` → `AUDIO_INTF2_SWITCH` + `Rear Headphone` |
| 输出 | 扬声器（无耳机回落） | `AUDIO_INTF2_SWITCH` + `Speaker` |
| 输出 | HDMI 音频 | `hw:%f,3` + `HDMI Jack` → `AUDIO_INTF3_SWITCH` |
| 输出 | DisplayPort 音频 | `hw:%f,4` → `DP_AUDIO_SWITCH` |
| 输入 | 前置 3.5mm 耳麦 | `Headset Mic Jack` → `AUDIO_INTF2_SWITCH` + `Headset Mic` |
| 输入 | 后置 3.5mm 麦克风 | `Rear Mic Jack` → `AUDIO_INTF2_SWITCH` + `Rear Mic` |
| 输入 | 后置线路输入 | `LineIn Jack` → `AUDIO_INTF2_SWITCH` + `LineIn` |
| 输入 | 内置麦克风（无外接麦回落） | `AUDIO_INTF2_SWITCH` + `Internal Mic` |

## 安装

预打包的通用 `noarch` RPM 与 `_all.deb` 发布在 [GitHub Releases](https://github.com/charlotte-linux/kirin9000c-linux-audio/releases/latest)（附 `SHA256SUMS`）。

**Fedora / openSUSE / RHEL 系（RPM）：**

```bash
sudo dnf install --nogpgcheck \
  https://github.com/charlotte-linux/kirin9000c-linux-audio/releases/download/v1.0.0/kirin9000c-linux-audio-1.0.0-1.noarch.rpm
```

**Debian / Ubuntu / Deepin 系（DEB）：**

```bash
curl -LO https://github.com/charlotte-linux/kirin9000c-linux-audio/releases/download/v1.0.0/kirin9000c-linux-audio_1.0.0-1_all.deb
sudo apt install ./kirin9000c-linux-audio_1.0.0-1_all.deb
```

**Arch Linux ARM 等其他发行版（脚本安装）：**

```bash
git clone https://github.com/charlotte-linux/kirin9000c-linux-audio.git
cd kirin9000c-linux-audio
sudo ./scripts/install.sh
# 跨分区安装到 /mnt 时追加：--target /mnt
```

安装完成后重启系统，或在当前用户会话重启音频服务生效：

```bash
# PipeWire（Fedora / Arch / Debian 12+ / Ubuntu 22.10+）
systemctl --user restart pipewire pipewire-pulse wireplumber

# PulseAudio
systemctl --user restart pulseaudio
```

## 验证与卸载

执行内置只读检查：

```bash
kirin9000c-audio-verify
```

卸载：
- **RPM**：`sudo dnf remove kirin9000c-linux-audio`
- **DEB**：`sudo apt remove kirin9000c-linux-audio`
- **脚本安装**：`sudo ./scripts/uninstall.sh`

## 配套项目

- **主线 6.18 内核**：[charlotte-linux/linux-kirin9000c-lts](https://github.com/charlotte-linux/linux-kirin9000c-lts)
- **Maleoon 910 内核模块**：[charlotte-linux/kirin9000c-hvgr-dkms](https://github.com/charlotte-linux/kirin9000c-hvgr-dkms)
- **无串口安全引导工具**：[charlotte-linux/kirin9000c-boot-harness](https://github.com/charlotte-linux/kirin9000c-boot-harness)
- **Wayland 图形兼容层**：[charlotte-linux/maleoon910-wayland-compat](https://github.com/charlotte-linux/maleoon910-wayland-compat)
- **Fedora TuneD CPU 调频配置**：[meanlint/kirin9000c-fedora-tuning](https://github.com/meanlint/kirin9000c-fedora-tuning)（台式机用户也可直接停用 `tuned`）

## 许可证

[MIT License](LICENSE)
